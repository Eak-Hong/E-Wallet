require("dotenv").config();

const express = require("express");
const cors = require("cors");
const {initializeApp, cert} = require("firebase-admin/app");
const {getFirestore} = require("firebase-admin/firestore");
const {getAuth} = require("firebase-admin/auth");

let serviceAccount;

if (process.env.FIREBASE_SERVICE_ACCOUNT_JSON) {
  serviceAccount = JSON.parse(
    process.env.FIREBASE_SERVICE_ACCOUNT_JSON
  );
} else {
  serviceAccount = require("./serviceAccountKey.json");
}

initializeApp({
  credential: cert(serviceAccount),
});

const db = getFirestore();
const auth = getAuth();

const oneSignalAppId = process.env.ONESIGNAL_APP_ID;
const oneSignalApiKey = process.env.ONESIGNAL_REST_API_KEY;

if (!oneSignalAppId || !oneSignalApiKey) {
  console.error("OneSignal configuration is missing.");
  process.exit(1);
}

console.log("OneSignal App ID loaded.");
console.log("OneSignal REST API Key loaded.");

const app = express();
app.use(cors());

app.use(express.json());

app.get("/", (req, res) => {
  res.json({
    success: true,
    message: "E-Wallet OneSignal backend is running.",
  });
});

app.get("/test-firebase", async (req, res) => {
  try {
    const snapshot = await db
        .collection("users")
        .limit(1)
        .get();

    res.json({
      success: true,
      message: "Firebase Admin connection is working.",
      usersFound: snapshot.size,
    });
  } catch (error) {
    console.error("Firebase connection error:", error);

    res.status(500).json({
      success: false,
      message: "Firebase Admin connection failed.",
    });
  }
});

app.post("/test-onesignal", async (req, res) => {
  try {
    const externalId = "ZdTYqONGtLXoWwkxkLFqiWMHoGe2";

    const response = await fetch(
        "https://api.onesignal.com/notifications",
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "Authorization":
              `Key ${oneSignalApiKey}`,
          },
          body: JSON.stringify({
            app_id: oneSignalAppId,
            include_aliases: {
              external_id: [externalId],
            },
            target_channel: "push",
            headings: {
              en: "E-Wallet Backend Test",
            },
            contents: {
              en: "OneSignal backend notification is working!",
            },
          }),
        },
    );

    const data = await response.json();

    console.log("OneSignal response:", data);

    if (!response.ok) {
      return res.status(response.status).json({
        success: false,
        message: "OneSignal request failed.",
        error: data,
      });
    }

    return res.status(200).json({
      success: true,
      message: "OneSignal notification sent.",
      data: data,
    });
  } catch (error) {
    console.error(
        "OneSignal error:",
        error,
    );

    return res.status(500).json({
      success: false,
      message: "Unable to send OneSignal notification.",
    });
  }
});

// ============================================================
// SEND TRANSFER NOTIFICATION
// ============================================================

app.post("/send-transfer-notification", async (req, res) => {
  try {
    // ----------------------------------------------------------
    // 1. Verify Firebase Authentication token
    // ----------------------------------------------------------

    const authHeader = req.headers.authorization || "";

    if (!authHeader.startsWith("Bearer ")) {
      return res.status(401).json({
        success: false,
        message: "Missing authentication token.",
      });
    }

    const idToken = authHeader.substring(7);

    const decodedToken = await auth.verifyIdToken(idToken);

    // IMPORTANT:
    // The sender ID comes from the verified Firebase token.
    const senderId = decodedToken.uid;

    // ----------------------------------------------------------
    // 2. Get transfer information
    // ----------------------------------------------------------

    const {receiverId, amount} = req.body;

    if (!receiverId) {
      return res.status(400).json({
        success: false,
        message: "Receiver ID is required.",
      });
    }

    if (typeof amount !== "number" || amount <= 0) {
      return res.status(400).json({
        success: false,
        message: "Valid transfer amount is required.",
      });
    }

    if (senderId === receiverId) {
      return res.status(400).json({
        success: false,
        message: "Sender and receiver cannot be the same.",
      });
    }

    // ----------------------------------------------------------
    // 3. Check receiver exists
    // ----------------------------------------------------------

    const receiverDoc = await db
        .collection("users")
        .doc(receiverId)
        .get();

    if (!receiverDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Receiver account not found.",
      });
    }

    // ----------------------------------------------------------
    // 4. Get sender information from Firestore
    // ----------------------------------------------------------

    const senderDoc = await db
        .collection("users")
        .doc(senderId)
        .get();

    if (!senderDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Sender account not found.",
      });
    }

    const senderData = senderDoc.data() || {};
    const senderName = senderData.fullName || "Someone";

    // ----------------------------------------------------------
    // 5. Send OneSignal push notification
    // ----------------------------------------------------------

    const response = await fetch(
        "https://api.onesignal.com/notifications",
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "Authorization": `Key ${oneSignalApiKey}`,
          },
          body: JSON.stringify({
            app_id: oneSignalAppId,

            include_aliases: {
              external_id: [receiverId],
            },

            target_channel: "push",

            headings: {
              en: "Money Received",
            },

            contents: {
              en:
                `${senderName} sent you $${amount.toFixed(2)}`,
            },
          }),
        },
    );

    const data = await response.json();

    console.log("OneSignal transfer response:", data);

    // ----------------------------------------------------------
    // 6. Handle OneSignal response
    // ----------------------------------------------------------

    if (!response.ok) {
      return res.status(response.status).json({
        success: false,
        message: "OneSignal request failed.",
        error: data,
      });
    }

    return res.status(200).json({
      success: true,
      message: "Transfer notification sent.",
      data: data,
    });
  } catch (error) {
    console.error(
        "Transfer notification error:",
        error,
    );

    return res.status(500).json({
      success: false,
      message: "Unable to send transfer notification.",
    });
  }
});

        app.get("/test-android", (req, res) => {
        res.json({
            success: true,
            message: "Android emulator can reach the OneSignal backend.",
        });
        });

const PORT = process.env.PORT || 3000;

app.listen(PORT, "0.0.0.0", () => {
  console.log(`OneSignal backend running on port ${PORT}`);
});