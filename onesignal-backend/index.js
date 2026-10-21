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
        // 1. Verify Firebase Authentication token.
        const authHeader = req.headers.authorization || "";

        if (!authHeader.startsWith("Bearer ")) {
          return res.status(401).json({
            success: false,
            message: "Missing authentication token.",
          });
        }

        const idToken = authHeader.substring(7);
        const decodedToken = await auth.verifyIdToken(idToken);
        const senderId = decodedToken.uid;

        // 2. Validate transfer information.
        const { receiverId, amount } = req.body;

        if (
          typeof receiverId !== "string" ||
          !receiverId.trim()
        ) {
          return res.status(400).json({
            success: false,
            message: "Receiver ID is required.",
          });
        }

        if (
          typeof amount !== "number" ||
          !Number.isFinite(amount) ||
          amount <= 0
        ) {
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

        // 3. Read both user profiles.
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
        const receiverData = receiverDoc.data() || {};

        const senderName = senderData.fullName || "Someone";
        const receiverName =
          receiverData.fullName || "the recipient";

        // Helper: send a push notification to a Firebase UID
        // registered as a OneSignal external_id.
        async function sendPushNotification({
          externalId,
          title,
          message,
        }) {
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
                  external_id: [externalId],
                },
                target_channel: "push",
                headings: {
                  en: title,
                },
                contents: {
                  en: message,
                },
              }),
            },
          );

          const data = await response.json();

          if (!response.ok) {
            const error = new Error(
              `OneSignal request failed for "${title}".`,
            );
            error.status = response.status;
            error.details = data;
            throw error;
          }

          return data;
        }

        // 4. Send the existing receiver notification first.
        const receiverNotification = await sendPushNotification({
          externalId: receiverId,
          title: "Money Received",
          message:
            `${senderName} sent you $${amount.toFixed(2)}`,
        });

        console.log(
          "OneSignal receiver notification response:",
          receiverNotification,
        );

        // 5. Send a confirmation push to the sender.
        const senderNotification = await sendPushNotification({
          externalId: senderId,
          title: "Money Sent",
          message:
            `You sent $${amount.toFixed(2)} to ${receiverName}`,
        });

        console.log(
          "OneSignal sender notification response:",
          senderNotification,
        );

        // 6. Return both notification responses.
        return res.status(200).json({
          success: true,
          message: "Sender and receiver notifications requested.",
          receiverNotification,
          senderNotification,
        });
      } catch (error) {
        console.error(
          "Transfer notification error:",
          error.message,
          error.details || "",
        );

        return res.status(error.status || 500).json({
          success: false,
          message: error.message ||
            "Unable to send transfer notification.",
          ...(error.details ? { error: error.details } : {}),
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



      /**
       * Send OneSignal push notifications for completed wallet transactions.
       *
       * Supported:
       * - Add Money
       * - Withdraw Money
       * - Utility Bill Payment
       * - Phone Top-Up
       */
      app.post("/send-payment-notification", async (req, res) => {
        let transactionRef;
        let claimed = false;

        try {
          // 1. Verify Firebase Authentication.
          const authHeader = req.headers.authorization || "";

          if (!authHeader.startsWith("Bearer ")) {
            return res.status(401).json({
              success: false,
              message: "Missing authentication token.",
            });
          }

          const decodedToken = await auth.verifyIdToken(
            authHeader.substring(7),
          );

          const userId = decodedToken.uid;
          const transactionId = String(
            req.body.transactionId || "",
          ).trim();

          if (
            !transactionId ||
            transactionId.includes("/") ||
            transactionId.length > 200
          ) {
            return res.status(400).json({
              success: false,
              message: "Valid transaction ID is required.",
            });
          }

          // 2. Read the saved transaction.
          transactionRef = db
            .collection("transactions")
            .doc(transactionId);

          const transactionDoc = await transactionRef.get();

          if (!transactionDoc.exists) {
            return res.status(404).json({
              success: false,
              message: "Transaction not found.",
            });
          }

          const transaction = transactionDoc.data() || {};

          if (transaction.userId !== userId) {
            return res.status(403).json({
              success: false,
              message: "You cannot notify another user's transaction.",
            });
          }

          if (
            String(transaction.status || "").toLowerCase() !==
            "completed"
          ) {
            return res.status(400).json({
              success: false,
              message: "Transaction is not completed.",
            });
          }

          // 3. Identify the transaction type.
          const method = String(
            transaction.method || "",
          ).trim().toLowerCase();

          const titleText = String(
            transaction.title || "",
          ).trim().toLowerCase();

          const amount = Math.abs(Number(transaction.amount));

          if (!Number.isFinite(amount) || amount <= 0) {
            return res.status(400).json({
              success: false,
              message: "Invalid transaction amount.",
            });
          }

          let notificationTitle;
          let notificationMessage;
          let notificationType;

          if (titleText.startsWith("withdraw money")) {
            if (method !== "bank account") {
              return res.status(400).json({
                success: false,
                message: "Unsupported withdrawal method.",
              });
            }

            notificationTitle = "Withdrawal Processed";
            notificationMessage =
              `Your withdrawal request for $${amount.toFixed(2)} ` +
              "has been processed in your E-Wallet.";
            notificationType = "withdrawn";
          } else if (titleText.startsWith("add money")) {
            const allowedMethods = [
              "bank account",
              "debit card",
              "credit card",
            ];

            if (!allowedMethods.includes(method)) {
              return res.status(400).json({
                success: false,
                message: "Unsupported add-money method.",
              });
            }

            notificationTitle = "Money Added Successfully";
            notificationMessage =
              `$${amount.toFixed(2)} has been added to your ` +
              "E-Wallet balance.";
            notificationType = "added";
            } else if (
              method === "utility bill" ||
              method === "utility bill payment" ||
              titleText.includes("bill payment")
            ) {
            const utilityType = String(
              transaction.utilityType ||
              transaction.billType ||
              "Utility",
            );

            const displayUtility =
              utilityType.charAt(0).toUpperCase() +
              utilityType.slice(1).toLowerCase();

            notificationTitle = "Utility Bill Payment Successful";
            notificationMessage =
              `Your ${displayUtility} bill payment of ` +
              `$${amount.toFixed(2)} was successful.`;
            notificationType = "utility_payment";
          } else if (method === "phone top-up") {
            notificationTitle = "Phone Top-Up Successful";
            notificationMessage =
              `Your phone top-up of $${amount.toFixed(2)} ` +
              "was successful.";
            notificationType = "phone_topup";
          } else {
            return res.status(400).json({
              success: false,
              message: "Unsupported transaction type.",
            });
          }

          // 4. Claim this transaction to prevent duplicate pushes.
          // A claim older than two minutes can be retried if a previous
          // server process stopped unexpectedly.
          const now = Date.now();
          const staleBefore = now - 2 * 60 * 1000;

          const alreadySent = await db.runTransaction(
            async (firestoreTransaction) => {
              const latestDoc = await firestoreTransaction.get(
                transactionRef,
              );

              if (!latestDoc.exists) {
                throw new Error("Transaction no longer exists.");
              }

              const latest = latestDoc.data() || {};

              if (latest.userId !== userId) {
                throw new Error("Transaction owner changed.");
              }

              if (
                String(latest.status || "").toLowerCase() !==
                "completed"
              ) {
                throw new Error("Transaction is not completed.");
              }

              if (
                latest.pushNotificationStatus === "sent"
              ) {
                return true;
              }

              const claimedAt = latest.pushNotificationClaimedAt;
              const claimedMillis =
                claimedAt && typeof claimedAt.toMillis === "function"
                  ? claimedAt.toMillis()
                  : 0;

              if (
                latest.pushNotificationStatus === "sending" &&
                claimedMillis > staleBefore
              ) {
                throw new Error(
                  "A notification request is already in progress.",
                );
              }

              firestoreTransaction.update(transactionRef, {
                pushNotificationStatus: "sending",
                pushNotificationClaimedAt:
                  require("firebase-admin/firestore").FieldValue
                    .serverTimestamp(),
              });

              return false;
            },
          );

          if (alreadySent) {
            return res.status(200).json({
              success: true,
              message: "Notification was already sent.",
              alreadySent: true,
            });
          }

          claimed = true;

          // 5. Send the OneSignal push to this user's external ID.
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
                  external_id: [userId],
                },
                target_channel: "push",
                headings: {
                  en: notificationTitle,
                },
                contents: {
                  en: notificationMessage,
                },
                data: {
                  type: notificationType,
                  transactionId,
                },
              }),
            },
          );

          const data = await response.json();

          if (!response.ok) {
            await transactionRef.update({
              pushNotificationStatus: "failed",
            });
            claimed = false;

            console.error("OneSignal payment error:", data);

            return res.status(502).json({
              success: false,
              message: "OneSignal could not send the notification.",
            });
          }

          // 6. Record that OneSignal accepted the request.
          await transactionRef.update({
            pushNotificationStatus: "sent",
            pushNotificationSentAt:
              require("firebase-admin/firestore").FieldValue
                .serverTimestamp(),
          });

          claimed = false;

          console.log(
            `OneSignal ${notificationType} notification requested ` +
            `for transaction ${transactionId}.`,
          );

          return res.status(200).json({
            success: true,
            message: "Payment notification requested.",
            data,
          });
        } catch (error) {
          console.error(
            "Payment notification error:",
            error.message,
          );

          // Release the claim after an error, allowing a later retry.
          if (claimed && transactionRef) {
            try {
              await transactionRef.update({
                pushNotificationStatus: "failed",
              });
            } catch (updateError) {
              console.error(
                "Unable to release notification claim:",
                updateError.message,
              );
            }
          }

          if (
            error.message ===
            "A notification request is already in progress."
          ) {
            return res.status(409).json({
              success: false,
              message: error.message,
            });
          }

          return res.status(500).json({
            success: false,
            message: "Unable to send payment notification.",
          });
        }
      });



app.listen(PORT, "0.0.0.0", () => {
  console.log(`OneSignal backend running on port ${PORT}`);
});
