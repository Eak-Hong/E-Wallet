
require("dotenv").config();

const crypto = require("crypto");
const {setGlobalOptions} = require("firebase-functions");
const {onRequest} = require("firebase-functions/https");
const {onDocumentCreated} = require("firebase-functions/firestore");
const {defineSecret} = require("firebase-functions/params");
const admin = require("firebase-admin");
const {BakongKHQR, MerchantInfo, khqrData} = require("bakong-khqr");

admin.initializeApp();

setGlobalOptions({
  maxInstances: 10,
});

// ============================================================
// SECRETS AND SHARED SERVICES
// ============================================================

const OTP_HMAC_SECRET = defineSecret("OTP_HMAC_SECRET");
const GOOGLE_SCRIPT_URL = defineSecret("GOOGLE_SCRIPT_URL");
const GOOGLE_SCRIPT_SHARED_SECRET =
  defineSecret("GOOGLE_SCRIPT_SHARED_SECRET");

const otpDb = admin.firestore();

// ============================================================
// GENERATE ADD MONEY KHQR
// ============================================================

// Keep this endpoint for testing only until Bakong KYC is approved.
// Do not use these temporary merchant details for real transactions.

exports.createAddMoneyKHQR = onRequest(async (req, res) => {
  if (req.method !== "POST") {
    return res.status(405).json({
      success: false,
      message: "Only POST requests are allowed.",
    });
  }

  try {
    const {
      amount,
      firstname,
      lastname,
      email,
      phone,
    } = req.body || {};

    const numericAmount = Number(amount);

    if (
      amount === undefined ||
      amount === null ||
      amount === "" ||
      !Number.isFinite(numericAmount) ||
      numericAmount <= 0
    ) {
      return res.status(400).json({
        success: false,
        message: "A valid amount is required.",
      });
    }

    if (!firstname || !lastname) {
      return res.status(400).json({
        success: false,
        message: "Firstname and lastname are required.",
      });
    }

    const transactionId =
      `EW${Date.now()}${Math.floor(Math.random() * 1000)}`;

    const merchantInfo = new MerchantInfo(
        "devit@abaa",
        "E-Wallet",
        "Phnom Penh",
        123456789,
        "DEVBKKHPXXX",
        {
          currency: khqrData.currency.usd,
          amount: numericAmount,
          billNumber: transactionId,
          storeLabel: "E-Wallet",
          terminalLabel: "E-Wallet",
          expirationTimestamp: Date.now() + 15 * 60 * 1000,
        },
    );

    const khqr = new BakongKHQR();
    const result = khqr.generateMerchant(merchantInfo);

    if (!result || !result.status || result.status.code !== 0) {
      return res.status(500).json({
        success: false,
        message: "Failed to generate KHQR.",
        error: result && result.status ? result.status : null,
      });
    }

    return res.status(200).json({
      success: true,
      transactionId: transactionId,
      amount: numericAmount,
      currency: "USD",
      qr: result.data.qr,
      md5: result.data.md5,
      customer: {
        firstname: firstname,
        lastname: lastname,
        email: email || "",
        phone: phone || "",
      },
    });
  } catch (error) {
    console.error("Create KHQR error:", error.message);

    return res.status(500).json({
      success: false,
      message: "Unable to generate KHQR.",
    });
  }
});

// ============================================================
// SEND TRANSACTION NOTIFICATION
// ============================================================

exports.sendTransactionNotification = onDocumentCreated(
    "transactions/{transactionId}",
    async (event) => {
      try {
        const snapshot = event.data;

        if (!snapshot) {
          console.log("No transaction data found.");
          return;
        }

        const transaction = snapshot.data();

        // Only process received E-Wallet transfers.
        if (transaction.type !== "Income") {
          console.log("Not a received transfer. Skipping notification.");
          return;
        }

        if (transaction.method !== "E-Wallet Transfer") {
          console.log("Not an E-Wallet transfer. Skipping notification.");
          return;
        }

        const receiverId = transaction.userId;
        const senderId = transaction.relatedUserId;

        if (!receiverId || !senderId) {
          console.log("Receiver or sender user ID is missing.");
          return;
        }

        const senderDoc = await admin
            .firestore()
            .collection("users")
            .doc(senderId)
            .get();

        const senderData = senderDoc.exists ? senderDoc.data() : {};
        const senderName =
          senderData && senderData.fullName ?
            senderData.fullName :
            "Someone";

        const amount =
          transaction.amount !== null &&
          transaction.amount !== undefined ?
            Number(transaction.amount) :
            0;

        const notificationTitle = "Money Received";
        const notificationMessage =
          `${senderName} sent you $${amount.toFixed(2)}.`;

        const transactionId = event.params.transactionId;

        // Create the in-app notification.
        const notificationRef = await admin
            .firestore()
            .collection("users")
            .doc(receiverId)
            .collection("notifications")
            .add({
              userId: receiverId,
              type: "transfer",
              amount: amount,
              personName: senderName,
              title: notificationTitle,
              message: notificationMessage,
              transactionId: transactionId,
              senderId: senderId,
              date: admin.firestore.FieldValue.serverTimestamp(),
              isRead: false,
            });

        console.log("In-app notification created:", notificationRef.id);

        // Retrieve the receiver's FCM tokens.
        const tokensSnapshot = await admin
            .firestore()
            .collection("users")
            .doc(receiverId)
            .collection("fcmTokens")
            .get();

        if (tokensSnapshot.empty) {
          console.log("No FCM tokens for receiver.");
          return;
        }

        const tokenEntries = tokensSnapshot.docs
            .map((doc) => ({
              ref: doc.ref,
              token: doc.data().token,
            }))
            .filter((entry) => entry.token);

        if (tokenEntries.length === 0) {
          console.log("No valid FCM tokens found.");
          return;
        }

        const tokens = tokenEntries.map((entry) => entry.token);

        const message = {
          notification: {
            title: notificationTitle,
            body: notificationMessage,
          },
          data: {
            type: "transfer",
            transactionId: transactionId,
            senderId: senderId,
            notificationId: notificationRef.id,
          },
          tokens: tokens,
        };

        const response = await admin
            .messaging()
            .sendEachForMulticast(message);

        console.log(
            `FCM sent: ${response.successCount} successful, ` +
            `${response.failureCount} failed.`,
        );

        // Remove invalid FCM token documents.
        const cleanupPromises = [];

        response.responses.forEach((sendResult, index) => {
          if (!sendResult.success) {
            const errorCode =
              sendResult.error && sendResult.error.code ?
                sendResult.error.code :
                null;

            if (
              errorCode ===
                "messaging/registration-token-not-registered" ||
              errorCode === "messaging/invalid-registration-token"
            ) {
              cleanupPromises.push(tokenEntries[index].ref.delete());
            }
          }
        });

        await Promise.all(cleanupPromises);

        console.log("FCM notification processing completed.");
      } catch (error) {
        console.error("FCM notification error:", error.message);
      }
    },
);

// ============================================================
// OTP HELPER FUNCTIONS
// ============================================================

/**
 * Sets CORS headers for OTP endpoints.
 * @param {Object} req - HTTP request.
 * @param {Object} res - HTTP response.
 * @return {void} No return value.
 */
function setOtpCors(req, res) {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Headers", "Authorization, Content-Type");
  res.set("Access-Control-Allow-Methods", "POST, OPTIONS");
}

/**
 * Verifies the Firebase ID token and retrieves the authenticated user.
 * @param {Object} req - HTTP request containing the bearer token.
 * @return {Promise<Object>} Authenticated Firebase user.
 */
async function requireOtpUser(req) {
  const authorization = req.get("Authorization") || "";
  const match = authorization.match(/^Bearer (.+)$/);

  if (!match) {
    throw new Error("UNAUTHENTICATED");
  }

  const decoded = await admin.auth().verifyIdToken(match[1]);
  const user = await admin.auth().getUser(decoded.uid);

  if (!user.email || user.disabled) {
    throw new Error("INVALID_ACCOUNT");
  }

  return user;
}

/**
 * Creates an HMAC hash for a user's OTP.
 * @param {string} uid - Firebase user ID.
 * @param {string} otp - One-time verification code.
 * @return {string} Hexadecimal HMAC hash.
 */
function hashOtp(uid, otp) {
  return crypto
      .createHmac("sha256", OTP_HMAC_SECRET.value())
      .update(`${uid}:${otp}`)
      .digest("hex");
}

/**
 * Compares two hexadecimal hashes using a timing-safe comparison.
 * @param {string} a - First hexadecimal hash.
 * @param {string} b - Second hexadecimal hash.
 * @return {boolean} Whether the hashes match.
 */
function safeEqualHex(a, b) {
  if (
    typeof a !== "string" ||
    typeof b !== "string" ||
    !/^[a-f0-9]{64}$/i.test(a) ||
    !/^[a-f0-9]{64}$/i.test(b)
  ) {
    return false;
  }

  return crypto.timingSafeEqual(
      Buffer.from(a, "hex"),
      Buffer.from(b, "hex"),
  );
}

/**
 * Handles CORS preflight and validates the HTTP method.
 * @param {Object} req - HTTP request.
 * @param {Object} res - HTTP response.
 * @return {boolean} Whether the request has been handled.
 */
function handleOtpMethod(req, res) {
  setOtpCors(req, res);

  if (req.method === "OPTIONS") {
    res.status(204).send("");
    return true;
  }

  if (req.method !== "POST") {
    res.status(405).json({
      success: false,
      message: "Only POST requests are allowed.",
    });
    return true;
  }

  return false;
}

/**
 * Checks whether a Firebase authentication error occurred.
 * @param {Error} error - Error to inspect.
 * @return {boolean} Whether the error is an authentication error.
 */
function isOtpAuthError(error) {
  return error.message === "UNAUTHENTICATED" ||
    error.message === "INVALID_ACCOUNT" ||
    error.code === "auth/argument-error" ||
    error.code === "auth/id-token-expired" ||
    error.code === "auth/invalid-id-token" ||
    error.code === "auth/user-disabled";
}

// ============================================================
// REQUEST OTP EMAIL
// ============================================================

exports.requestEmailOtp = onRequest(
    {
      secrets: [
        OTP_HMAC_SECRET,
        GOOGLE_SCRIPT_URL,
        GOOGLE_SCRIPT_SHARED_SECRET,
      ],
      maxInstances: 5,
    },
    async (req, res) => {
      if (handleOtpMethod(req, res)) {
        return;
      }

      try {
        const user = await requireOtpUser(req);
        const uid = user.uid;
        const now = Date.now();

        const rateRef = otpDb.collection("otpRateLimits").doc(uid);
        const otpRef = otpDb.collection("email_otps").doc(uid);

        // Enforce one OTP request per 60 seconds per account.
        await otpDb.runTransaction(async (tx) => {
          const rateDoc = await tx.get(rateRef);
          let lastSentAt = 0;

          if (rateDoc.exists) {
            const rateData = rateDoc.data();

            if (
              rateData.lastSentAt &&
              typeof rateData.lastSentAt.toMillis === "function"
            ) {
              lastSentAt = rateData.lastSentAt.toMillis();
            }
          }

          if (now - lastSentAt < 60000) {
            throw new Error("OTP_COOLDOWN");
          }

          tx.set(rateRef, {
            lastSentAt: admin.firestore.Timestamp.fromMillis(now),
          });
        });

        const otp = String(crypto.randomInt(100000, 1000000));
        const expiresAt = admin.firestore.Timestamp.fromMillis(
            now + 5 * 60 * 1000,
        );

        // Only the backend writes this verification record.
        await otpRef.set({
          userId: uid,
          email: user.email,
          otpHash: hashOtp(uid, otp),
          expiresAt: expiresAt,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          attempts: 0,
          used: false,
        });

        // Google Apps Script remains the email sender.
        const body = new URLSearchParams({
          email: user.email,
          otp: otp,
          secret: GOOGLE_SCRIPT_SHARED_SECRET.value(),
        });

        const emailResponse = await fetch(GOOGLE_SCRIPT_URL.value(), {
          method: "POST",
          headers: {
            "Content-Type": "application/x-www-form-urlencoded",
          },
          body: body.toString(),
          redirect: "follow",
        });

        const responseText = await emailResponse.text();
        let emailResult = null;

        try {
          emailResult = JSON.parse(responseText);
        } catch (parseError) {
          // Do not log the response body or OTP.
          emailResult = null;
        }

        if (
          !emailResponse.ok ||
          !emailResult ||
          emailResult.success !== true
        ) {
          await otpRef.delete();

          return res.status(502).json({
            success: false,
            message: "Unable to send verification email.",
          });
        }

        // Never return the OTP to Flutter or log it.
        return res.status(200).json({
          success: true,
          message: "Verification email sent.",
        });
      } catch (error) {
        if (error.message === "OTP_COOLDOWN") {
          return res.status(429).json({
            success: false,
            message: "Please wait before requesting another code.",
          });
        }

        if (isOtpAuthError(error)) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        console.error("Request OTP failed:", error.message);

        return res.status(500).json({
          success: false,
          message: "Unable to request verification code.",
        });
      }
    },
);

// ============================================================
// VERIFY OTP
// ============================================================

exports.verifyEmailOtp = onRequest(
    {
      secrets: [OTP_HMAC_SECRET],
      maxInstances: 5,
    },
    async (req, res) => {
      if (handleOtpMethod(req, res)) {
        return;
      }

      try {
        const user = await requireOtpUser(req);
        const otp = String(
            req.body && req.body.otp ? req.body.otp : "",
        );

        if (!/^\d{6}$/.test(otp)) {
          return res.status(400).json({
            success: false,
            message: "Invalid or expired verification code.",
          });
        }

        const otpRef = otpDb.collection("email_otps").doc(user.uid);
        const enteredHash = hashOtp(user.uid, otp);

        const result = await otpDb.runTransaction(async (tx) => {
          const snapshot = await tx.get(otpRef);

          if (!snapshot.exists) {
            return "INVALID";
          }

          const data = snapshot.data();
          const now = Date.now();

          if (
            data.used === true ||
            !data.expiresAt ||
            data.expiresAt.toMillis() <= now ||
            data.userId !== user.uid ||
            data.email !== user.email
          ) {
            return "INVALID";
          }

          const attempts = Number(data.attempts || 0);

          if (attempts >= 5) {
            return "INVALID";
          }

          if (!safeEqualHex(data.otpHash, enteredHash)) {
            tx.update(otpRef, {
              attempts: attempts + 1,
            });

            return "INVALID";
          }

          // Mark used atomically to prevent OTP reuse.
          tx.update(otpRef, {
            used: true,
            verifiedAt: admin.firestore.FieldValue.serverTimestamp(),
          });

          return "VERIFIED";
        });

        if (result !== "VERIFIED") {
          return res.status(400).json({
            success: false,
            message: "Invalid or expired verification code.",
          });
        }

        return res.status(200).json({
          success: true,
          message: "Verification successful.",
        });
      } catch (error) {
        if (isOtpAuthError(error)) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        console.error("Verify OTP failed:", error.message);

        return res.status(500).json({
          success: false,
          message: "Unable to verify code.",
        });
      }
    },
);
