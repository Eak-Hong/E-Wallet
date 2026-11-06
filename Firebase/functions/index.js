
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
        const transactionId = event.params.transactionId;

        const userId = transaction.userId;
        const method = String(transaction.method || "");
        const type = String(transaction.type || "");
        const amount = Math.abs(Number(transaction.amount));

        if (
          !userId ||
          !Number.isFinite(amount) ||
          amount <= 0
        ) {
          console.log("Invalid transaction data. Skipping.");
          return;
        }

        // ------------------------------------------------------
        // DETERMINE NOTIFICATION TYPE
        // ------------------------------------------------------

        let notificationType;
        let notificationTitle;
        let notificationMessage;
        let personName = "";
        let senderId = "";

        // INCOMING E-WALLET TRANSFER
        if (
          type === "Income" &&
          method === "E-Wallet Transfer"
        ) {
          senderId = transaction.relatedUserId || "";

          if (!senderId) {
            console.log("Sender ID is missing. Skipping.");
            return;
          }

          const senderDoc = await admin
              .firestore()
              .collection("users")
              .doc(senderId)
              .get();

          const senderData = senderDoc.exists ?
            senderDoc.data() :
            {};

          personName = senderData.fullName || "Someone";
          notificationType = "transfer";
          notificationTitle = "Money Received";
          notificationMessage =
            `${personName} sent you $${amount.toFixed(2)}.`;
        } else if (
          // UTILITY BILL PAYMENT: Flutter and backend formats
          (
            type.toLowerCase() === "expense" &&
            [
              "Utility Bill",
              "Utility Bill Payment",
            ].includes(method)
          ) &&
          String(transaction.status || "").toLowerCase() ===
            "completed"
        ) {
          const utilityType = String(
              transaction.utilityType ||
              transaction.billType ||
              "utility",
          );

          const displayUtility =
            utilityType.charAt(0).toUpperCase() +
            utilityType.slice(1).toLowerCase();

          notificationType = "utility_payment";
          notificationTitle = "Utility Bill Payment Successful";
          notificationMessage =
            `Your ${displayUtility} bill payment of ` +
            `$${amount.toFixed(2)} was successful.`;
          personName = `${displayUtility} bill`;
        } else {
          console.log(
              `Transaction ${transactionId} does not match ` +
              "a supported notification type. Skipping.",
          );
          return;
        }

        // ------------------------------------------------------
        // CREATE IN-APP NOTIFICATION FOR TRANSFERS ONLY
        //
        // Flutter's UtilityBillService already creates its own
        // in-app utility notification. Avoid creating a duplicate.
        // ------------------------------------------------------

        let notificationId = "";

        if (notificationType === "transfer") {
          const notificationRef = await admin
              .firestore()
              .collection("users")
              .doc(userId)
              .collection("notifications")
              .add({
                userId: userId,
                type: notificationType,
                amount: amount,
                personName: personName,
                title: notificationTitle,
                message: notificationMessage,
                transactionId: transactionId,
                senderId: senderId,
                date: admin.firestore.FieldValue.serverTimestamp(),
                isRead: false,
              });

          notificationId = notificationRef.id;

          console.log(
              "Transfer in-app notification created:",
              notificationId,
          );
        }

        // ------------------------------------------------------
        // GET FCM TOKENS
        // ------------------------------------------------------

        const tokensSnapshot = await admin
            .firestore()
            .collection("users")
            .doc(userId)
            .collection("fcmTokens")
            .get();

        if (tokensSnapshot.empty) {
          console.log("No FCM tokens found for:", userId);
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

        // ------------------------------------------------------
        // SEND DEVICE PUSH NOTIFICATION
        // ------------------------------------------------------

        const dataPayload = {
          type: notificationType,
          transactionId: String(transactionId),
        };

        if (notificationId) {
          dataPayload.notificationId = notificationId;
        }

        if (senderId) {
          dataPayload.senderId = senderId;
        }

        const message = {
          notification: {
            title: notificationTitle,
            body: notificationMessage,
          },
          data: dataPayload,
          tokens: tokenEntries.map((entry) => entry.token),
        };

        const response = await admin
            .messaging()
            .sendEachForMulticast(message);

        console.log(
            `${notificationType} push notifications: ` +
            `${response.successCount} successful, ` +
            `${response.failureCount} failed.`,
        );

        // ------------------------------------------------------
        // REMOVE INVALID FCM TOKENS
        // ------------------------------------------------------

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
              errorCode ===
                "messaging/invalid-registration-token"
            ) {
              cleanupPromises.push(
                  tokenEntries[index].ref.delete(),
              );
            }
          }
        });

        await Promise.all(cleanupPromises);

        console.log(
            `Notification processing completed for ${transactionId}.`,
        );
      } catch (error) {
        console.error(
            "Transaction notification error:",
            error.message,
        );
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


/* ============================================================
            SUSPICIOUS TRANSACTION DETECTION
            Initial version: detect and create review alerts.
            ============================================================ */

const FRAUD_RULES = {
  amountLow: 1000,
  amountMedium: 5000,
  amountHigh: 10000,
  frequencyCount: 5,
  frequencyWindowMs: 10 * 60 * 1000,
  repeatedRecipientCount: 3,
  historyLimit: 100,
  unusualAmountMultiplier: 3,
  unusualAmountMinimum: 500,
};

/**
           * Convert Firestore timestamps or JavaScript dates to milliseconds.
           * @param {*} value Date or Firestore timestamp.
           * @return {number} Milliseconds, or zero if invalid.
           */
function fraudTimestampMs(value) {
  if (value && typeof value.toMillis === "function") {
    return value.toMillis();
  }

  if (value instanceof Date) {
    return value.getTime();
  }

  if (typeof value === "number" && Number.isFinite(value)) {
    return value;
  }

  return 0;
}

/**
           * Determine whether a transaction is completed.
           * Existing records without a status are accepted because the current
           * app writes transaction history after a successful wallet operation.
           * @param {Object} transaction Transaction data.
           * @return {boolean} Whether the record can be evaluated.
           */
function isFraudCompletedTransaction(transaction) {
  if (!transaction.status) {
    return true;
  }

  return [
    "completed",
    "success",
    "successful",
  ].includes(String(transaction.status).toLowerCase());
}

/**
           *  * Analyze a new transaction and save a fraud alert when needed.
           */
exports.detectSuspiciousTransaction = onDocumentCreated(
    "transactions/{transactionId}",
    async (event) => {
      const snapshot = event.data;

      if (!snapshot) {
        return;
      }

      const transaction = snapshot.data();
      const transactionId = event.params.transactionId;
      const userId = transaction.userId;

      if (!userId || !isFraudCompletedTransaction(transaction)) {
        return;
      }

      const amountValue = Number(transaction.amount);

      if (
        !Number.isFinite(amountValue) ||
                  amountValue === 0
      ) {
        return;
      }

      const amount = Math.abs(amountValue);
      const isOutgoingTransfer =
                  transaction.type === "Expense" &&
                  (
                    transaction.method === "E-Wallet Transfer" ||
                    String(transaction.title || "").startsWith("Sent to")
                  );

      const recipientId =
                  transaction.relatedUserId ||
                  transaction.recipientId ||
                  null;

      const now = Date.now();
      const windowStart = now - FRAUD_RULES.frequencyWindowMs;

      const reasons = [];
      let riskScore = 0;

      try {
        // Read recent transactions for this user.
        // Filtering in code avoids a compound index for this query.
        const historySnapshot = await admin
            .firestore()
            .collection("transactions")
            .where("userId", "==", userId)
            .limit(FRAUD_RULES.historyLimit)
            .get();

        const history = historySnapshot.docs
            .filter((doc) => doc.id !== transactionId)
            .map((doc) => doc.data())
            .filter((item) =>
              isFraudCompletedTransaction(item),
            );

        // --------------------------------------------------------
        // RULE 1: LARGE TRANSACTION AMOUNT
        // --------------------------------------------------------

        if (amount >= FRAUD_RULES.amountHigh) {
          riskScore += 4;
          reasons.push(
              `Large transaction: $${amount.toFixed(2)}`,
          );
        } else if (amount >= FRAUD_RULES.amountMedium) {
          riskScore += 3;
          reasons.push(
              `Elevated transaction amount: $${amount.toFixed(2)}`,
          );
        } else if (amount >= FRAUD_RULES.amountLow) {
          riskScore += 2;
          reasons.push(
              `Transaction amount exceeds $1,000`,
          );
        }

        // --------------------------------------------------------
        // RULE 2: TRANSACTION FREQUENCY WITHIN 10 MINUTES
        // --------------------------------------------------------

        const recentCount = history.filter((item) => {
          const time = fraudTimestampMs(item.date);

          return time >= windowStart && time <= now;
        }).length + 1;

        if (recentCount >= FRAUD_RULES.frequencyCount) {
          riskScore += 2;
          reasons.push(
              `${recentCount} transactions within 10 minutes`,
          );
        }

        // --------------------------------------------------------
        // RULE 3: REPEATED TRANSFERS TO THE SAME RECIPIENT
        // --------------------------------------------------------

        if (isOutgoingTransfer && recipientId) {
          const repeatedCount = history.filter((item) => {
            const sameRecipient =
                        (item.relatedUserId || item.recipientId) ===
                        recipientId;

            const outgoing =
                        item.type === "Expense" &&
                        (
                          item.method === "E-Wallet Transfer" ||
                          String(item.title || "").startsWith("Sent to")
                        );

            const time = fraudTimestampMs(item.date);

            return sameRecipient &&
                        outgoing &&
                        time >= windowStart &&
                        time <= now;
          }).length + 1;

          if (
            repeatedCount >=
                      FRAUD_RULES.repeatedRecipientCount
          ) {
            riskScore += 2;
            reasons.push(
                `${repeatedCount} recent transfers to the same recipient`,
            );
          }
        }

        // --------------------------------------------------------
        // RULE 4: AMOUNT UNUSUAL COMPARED WITH RECENT HISTORY
        // --------------------------------------------------------

        const historicalAmounts = history
            .filter((item) => {
              const type = String(item.type || "");

              return (
                ["Income", "Expense"].includes(type) &&
                          isFraudCompletedTransaction(item) &&
                          Number.isFinite(Number(item.amount)) &&
                          Number(item.amount) !== 0
              );
            })
            .slice(0, 20)
            .map((item) => Math.abs(Number(item.amount)));

        if (historicalAmounts.length >= 5) {
          const averageAmount =
                      historicalAmounts.reduce(
                          (sum, value) => sum + value,
                          0,
                      ) / historicalAmounts.length;

          if (
            averageAmount >=
                        FRAUD_RULES.unusualAmountMinimum &&
                      amount >=
                        averageAmount *
                        FRAUD_RULES.unusualAmountMultiplier
          ) {
            riskScore += 3;
            reasons.push(
                "Transaction is unusually large compared with recent history",
            );
          }
        }

        // --------------------------------------------------------
        // RULE 5: RISK CLASSIFICATION
        // --------------------------------------------------------

        let riskLevel = "low";

        if (riskScore >= 5) {
          riskLevel = "high";
        } else if (riskScore >= 2) {
          riskLevel = "medium";
        }

        if (riskScore === 0) {
          console.log(
              `Transaction ${transactionId}: low risk, no alert.`,
          );
          return;
        }

        // --------------------------------------------------------
        // SAVE ALERT FOR ADMIN REVIEW
        // --------------------------------------------------------

        const alertRef = admin
            .firestore()
            .collection("fraudAlerts")
            .doc(transactionId);

        await alertRef.create({
          transactionId: transactionId,
          userId: userId,
          amount: amount,
          currency: transaction.currency || "USD",
          transactionType: transaction.type || "Unknown",
          method: transaction.method || "Unknown",
          recipientId: recipientId,
          riskScore: riskScore,
          riskLevel: riskLevel,
          reasons: reasons,
          reviewStatus: "pending",
          detectionVersion: 1,
          createdAt: require("firebase-admin/firestore")
              .FieldValue.serverTimestamp(),
        });

        console.log(
            `Fraud alert created for ${transactionId}: ` +
                      `${riskLevel} risk (${riskScore} points).`,
        );
      } catch (error) {
        // Alert errors must not be mistaken for transaction blocking.
        console.error(
            `Fraud detection failed for ${transactionId}:`,
            error.message,
        );
      }
    },
);


/* ============================================================
    * ADMIN-ONLY FRAUD ALERT API
    * Does not require changes to Firestore security rules.
    * ============================================================
    */

const FRAUD_REVIEW_STATUSES = [
  "pending",
  "reviewed",
  "dismissed",
  "confirmed_fraud",
];

/**
 * Verifies that the request comes from an enabled admin account.
 * @param {Object} req - HTTP request containing the bearer token.
 * @return {Promise<Object>} Verified admin UID and email.
 */
async function requireAdminUser(req) {
  const authorization = req.get("Authorization") || "";
  const match = authorization.match(/^Bearer (.+)$/);

  if (!match) {
    throw new Error("UNAUTHENTICATED");
  }

  const decoded = await admin.auth().verifyIdToken(match[1]);

  if (decoded.admin !== true) {
    throw new Error("ADMIN_REQUIRED");
  }

  const user = await admin.auth().getUser(decoded.uid);

  if (user.disabled || !user.email) {
    throw new Error("INVALID_ACCOUNT");
  }

  return {
    uid: user.uid,
    email: user.email,
  };
}

/**
 * Converts a fraud alert document into JSON-safe data.
 * @param {Object} doc - Firestore fraud alert document.
 * @return {Object} Serialized fraud alert.
 */
function serializeFraudAlert(doc) {
  const data = doc.data();

  return {
    id: doc.id,
    transactionId: data.transactionId || doc.id,
    userId: data.userId || "",
    amount: Number(data.amount || 0),
    currency: data.currency || "USD",
    transactionType: data.transactionType || "Unknown",
    method: data.method || "Unknown",
    recipientId: data.recipientId || null,
    riskScore: Number(data.riskScore || 0),
    riskLevel: data.riskLevel || "low",
    reasons: Array.isArray(data.reasons) ? data.reasons : [],
    reviewStatus: data.reviewStatus || "pending",
    createdAt: data.createdAt && data.createdAt.toDate ?
          data.createdAt.toDate().toISOString() :
          null,
    reviewedAt: data.reviewedAt && data.reviewedAt.toDate ?
          data.reviewedAt.toDate().toISOString() :
          null,
    reviewedBy: data.reviewedBy || null,
    reviewNotes: data.reviewNotes || "",
  };
}

/**
     * GET is intentionally not used: this endpoint accepts POST only.
     * Body:
     * {
     *   "riskLevel": "high",
     *   "reviewStatus": "pending",
     *   "pageSize": 20,
     *   "cursor": "previous-alert-document-id"
     * }
     */
exports.getFraudAlerts = onRequest(
    {maxInstances: 5},
    async (req, res) => {
      setOtpCors(req, res);

      if (req.method === "OPTIONS") {
        return res.status(204).send("");
      }

      if (req.method !== "POST") {
        return res.status(405).json({
          success: false,
          message: "Only POST requests are allowed.",
        });
      }

      try {
        await requireAdminUser(req);

        const body = req.body || {};
        const riskLevel = body.riskLevel || "all";
        const reviewStatus = body.reviewStatus || "all";

        if (
          riskLevel !== "all" &&
              !["low", "medium", "high"].includes(riskLevel)
        ) {
          return res.status(400).json({
            success: false,
            message: "Invalid risk level.",
          });
        }

        if (
          reviewStatus !== "all" &&
              !FRAUD_REVIEW_STATUSES.includes(reviewStatus)
        ) {
          return res.status(400).json({
            success: false,
            message: "Invalid review status.",
          });
        }

        const requestedSize = Number(body.pageSize || 20);

        if (
          !Number.isInteger(requestedSize) ||
              requestedSize < 1 ||
              requestedSize > 50
        ) {
          return res.status(400).json({
            success: false,
            message: "pageSize must be between 1 and 50.",
          });
        }

        let query = admin.firestore()
            .collection("fraudAlerts");

        if (riskLevel !== "all") {
          query = query.where("riskLevel", "==", riskLevel);
        }

        if (reviewStatus !== "all") {
          query = query.where("reviewStatus", "==", reviewStatus);
        }

        query = query
            .orderBy("createdAt", "desc")
            .limit(requestedSize);

        if (body.cursor !== undefined && body.cursor !== null) {
          if (
            typeof body.cursor !== "string" ||
                body.cursor.length < 1 ||
                body.cursor.length > 200
          ) {
            return res.status(400).json({
              success: false,
              message: "Invalid pagination cursor.",
            });
          }

          const cursorDoc = await admin.firestore()
              .collection("fraudAlerts")
              .doc(body.cursor)
              .get();

          if (!cursorDoc.exists) {
            return res.status(400).json({
              success: false,
              message: "Pagination cursor was not found.",
            });
          }

          query = query.startAfter(cursorDoc);
        }

        const snapshot = await query.get();
        const alerts = snapshot.docs.map(serializeFraudAlert);
        const lastDoc = snapshot.docs[snapshot.docs.length - 1];

        return res.status(200).json({
          success: true,
          alerts: alerts,
          nextCursor: snapshot.docs.length === requestedSize ?
                lastDoc.id :
                null,
        });
      } catch (error) {
        if (
          error.message === "UNAUTHENTICATED" ||
              error.code === "auth/argument-error" ||
              error.code === "auth/id-token-expired" ||
              error.code === "auth/invalid-id-token"
        ) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        if (error.message === "ADMIN_REQUIRED") {
          return res.status(403).json({
            success: false,
            message: "Admin access required.",
          });
        }

        if (error.message === "INVALID_ACCOUNT") {
          return res.status(403).json({
            success: false,
            message: "This account cannot access the admin API.",
          });
        }

        console.error("getFraudAlerts failed:", error);

        return res.status(500).json({
          success: false,
          message: "Unable to load fraud alerts.",
        });
      }
    },
);


/**
       * Admin-only approval for pending Add Money requests.
       * Credits the wallet and completes the request atomically.
       */
exports.approveAddMoneyRequest = onRequest(
    {maxInstances: 5},
    async (req, res) => {
      setOtpCors(req, res);

      if (req.method === "OPTIONS") {
        return res.status(204).send("");
      }

      if (req.method !== "POST") {
        return res.status(405).json({
          success: false,
          message: "Only POST requests are allowed.",
        });
      }

      try {
        const reviewer = await requireAdminUser(req);
        const body = req.body || {};
        const requestId = body.requestId;

        if (
          typeof requestId !== "string" ||
                requestId.trim().length < 1 ||
                requestId.length > 200 ||
                requestId.includes("/")
        ) {
          return res.status(400).json({
            success: false,
            message: "Invalid Add Money request ID.",
          });
        }

        const db = admin.firestore();
        const {FieldValue, Timestamp} =
                require("firebase-admin/firestore");

        const requestRef = db.collection("transactions").doc(requestId);
        const now = new Date();
        const cambodiaNow = new Date(now.getTime() + 7 * 60 * 60 * 1000);
        const today = [
          cambodiaNow.getUTCFullYear(),
          String(cambodiaNow.getUTCMonth() + 1).padStart(2, "0"),
          String(cambodiaNow.getUTCDate()).padStart(2, "0"),
        ].join("-");

        const todayStartUtc = new Date(
            Date.UTC(
                cambodiaNow.getUTCFullYear(),
                cambodiaNow.getUTCMonth(),
                cambodiaNow.getUTCDate(),
            ) - 7 * 60 * 60 * 1000,
        );
        const tomorrowStartUtc = new Date(
            todayStartUtc.getTime() + 24 * 60 * 60 * 1000,
        );

        const result = await db.runTransaction(async (transaction) => {
          const requestDoc = await transaction.get(requestRef);

          if (!requestDoc.exists) {
            return {error: "NOT_FOUND"};
          }

          const request = requestDoc.data();

          if (
            request.requestType !== "add_money" ||
                  request.requestStatus !== "pending" ||
                  String(request.status || "").toLowerCase() !== "pending"
          ) {
            return {error: "NOT_PENDING"};
          }

          const userId = request.userId;
          const walletId = request.walletId;
          const amount = request.amount;


          if (
            typeof userId !== "string" ||
                    !userId.trim() ||
                    typeof walletId !== "string" ||
                    !walletId.trim() ||
                    typeof amount !== "number" ||
                    !Number.isFinite(amount) ||
                    amount < 1 ||
                    amount > 50000
          ) {
            return {error: "INVALID_REQUEST"};
          }

          const walletRef = db.collection("wallets").doc(userId);
          const walletDoc = await transaction.get(walletRef);


          if (!walletDoc.exists) {
            return {error: "WALLET_NOT_FOUND"};
          }

          const wallet = walletDoc.data();

          if (
            typeof wallet.walletId !== "string" ||
                    wallet.walletId !== walletId
          ) {
            return {error: "WALLET_ID_MISMATCH"};
          }

          const balance = wallet.balance;
          if (
            typeof balance !== "number" ||
                  !Number.isFinite(balance) ||
                  balance < 0
          ) {
            return {error: "INVALID_BALANCE"};
          }

          const historyQuery = db.collection("transactions")
              .where("userId", "==", userId)
              .where("type", "==", "Income")
              .where(
                  "date",
                  ">=",
                  Timestamp.fromDate(todayStartUtc),
              )
              .where(
                  "date",
                  "<",
                  Timestamp.fromDate(tomorrowStartUtc),
              );

          const historySnapshot = await transaction.get(historyQuery);
          let historyTotal = 0;

          for (const doc of historySnapshot.docs) {
            const item = doc.data();
            if (
              String(item.status || "").toLowerCase() === "completed"&&
                (
                  item.requestType === "add_money" ||
                  String(item.title || "").startsWith("Add Money")
                )
            ) {
              const itemAmount = item.amount;
              if (
                typeof itemAmount === "number" &&
                      Number.isFinite(itemAmount) &&
                      itemAmount > 0
              ) {
                historyTotal += itemAmount;
              }
            }
          }

          const storedTotal = wallet.addMoneyDailyDate === today &&
                    typeof wallet.addMoneyDailyTotal === "number" &&
                    Number.isFinite(wallet.addMoneyDailyTotal) ?
                    wallet.addMoneyDailyTotal :
                    0;

          const todayTotal = Math.max(storedTotal, historyTotal);

          if (todayTotal + amount > 50000) {
            return {error: "DAILY_LIMIT"};
          }

          transaction.set(
              walletRef,
              {
                balance: balance + amount,
                currency: "USD",
                addMoneyDailyDate: today,
                addMoneyDailyTotal: todayTotal + amount,
                updatedAt: FieldValue.serverTimestamp(),
              },
              {merge: true},
          );

          transaction.update(requestRef, {
            status: "completed",
            requestStatus: "completed",
            approvedBy: {
              uid: reviewer.uid,
              email: reviewer.email,
            },
            approvedAt: FieldValue.serverTimestamp(),
          });

          return {success: true, amount: amount};
        });

        if (result.error) {
          const responses = {
            NOT_FOUND: [404, "Add Money request not found."],
            NOT_PENDING: [409, "This request is no longer pending."],
            INVALID_REQUEST: [400, "Invalid Add Money request data."],
            WALLET_NOT_FOUND: [404, "Wallet not found."],
            WALLET_ID_MISMATCH: [
              409,
              "The request wallet ID does not match the user's wallet.",
            ],
            INVALID_BALANCE: [409, "Wallet balance is invalid."],
            DAILY_LIMIT: [409, "The daily Add Money limit would be exceeded."],
          };
          const [statusCode, message] = responses[result.error] ||
              [400, "Unable to approve request."];

          return res.status(statusCode).json({
            success: false,
            message: message,
          });
        }

        return res.status(200).json({
          success: true,
          message: "Add Money request approved.",
          requestId: requestId,
          amount: result.amount,
        });
      } catch (error) {
        if (
          error.message === "UNAUTHENTICATED" ||
                error.code === "auth/argument-error" ||
                error.code === "auth/id-token-expired" ||
                error.code === "auth/invalid-id-token"
        ) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        if (error.message === "ADMIN_REQUIRED") {
          return res.status(403).json({
            success: false,
            message: "Admin access required.",
          });
        }

        if (error.message === "INVALID_ACCOUNT") {
          return res.status(403).json({
            success: false,
            message: "This account cannot access the admin API.",
          });
        }

        console.error("approveAddMoneyRequest failed:", error);

        return res.status(500).json({
          success: false,
          message: "Unable to approve Add Money request.",
        });
      }
    },
);


/**
     * Reviews an existing fraud alert.
     *
     * Body:
     * {
     *   "alertId": "transaction-document-id",
     *   "reviewStatus": "confirmed_fraud",
     *   "reviewNotes": "Reason for this decision"
     * }
     */
exports.reviewFraudAlert = onRequest(
    {maxInstances: 5},
    async (req, res) => {
      setOtpCors(req, res);

      if (req.method === "OPTIONS") {
        return res.status(204).send("");
      }

      if (req.method !== "POST") {
        return res.status(405).json({
          success: false,
          message: "Only POST requests are allowed.",
        });
      }

      try {
        const reviewer = await requireAdminUser(req);
        const body = req.body || {};

        const alertId = body.alertId;
        const reviewStatus = body.reviewStatus;
        const reviewNotes = body.reviewNotes === undefined ?
              "" :
              body.reviewNotes;

        if (
          typeof alertId !== "string" ||
              alertId.length < 1 ||
              alertId.length > 200 ||
              alertId.includes("/")
        ) {
          return res.status(400).json({
            success: false,
            message: "Invalid alert ID.",
          });
        }

        if (
          !FRAUD_REVIEW_STATUSES.includes(reviewStatus) ||
              reviewStatus === "pending"
        ) {
          return res.status(400).json({
            success: false,
            message: "Choose reviewed, dismissed, or confirmed_fraud.",
          });
        }

        if (
          typeof reviewNotes !== "string" ||
              reviewNotes.length > 2000
        ) {
          return res.status(400).json({
            success: false,
            message: "Review notes must be at most 2,000 characters.",
          });
        }

        const alertRef = admin.firestore()
            .collection("fraudAlerts")
            .doc(alertId);

        const result = await admin.firestore().runTransaction(
            async (transaction) => {
              const alertDoc = await transaction.get(alertRef);

              if (!alertDoc.exists) {
                return false;
              }

              transaction.update(alertRef, {
                reviewStatus: reviewStatus,
                reviewNotes: reviewNotes.trim(),
                reviewedBy: {
                  uid: reviewer.uid,
                  email: reviewer.email,
                },
                reviewedAt: require("firebase-admin/firestore")
                    .FieldValue.serverTimestamp(),
              });

              return true;
            },
        );

        if (!result) {
          return res.status(404).json({
            success: false,
            message: "Fraud alert not found.",
          });
        }

        return res.status(200).json({
          success: true,
          message: "Fraud alert review saved.",
          alertId: alertId,
          reviewStatus: reviewStatus,
        });
      } catch (error) {
        if (
          error.message === "UNAUTHENTICATED" ||
              error.code === "auth/argument-error" ||
              error.code === "auth/id-token-expired" ||
              error.code === "auth/invalid-id-token"
        ) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        if (error.message === "ADMIN_REQUIRED") {
          return res.status(403).json({
            success: false,
            message: "Admin access required.",
          });
        }

        if (error.message === "INVALID_ACCOUNT") {
          return res.status(403).json({
            success: false,
            message: "This account cannot access the admin API.",
          });
        }

        console.error("reviewFraudAlert failed:", error);

        return res.status(500).json({
          success: false,
          message: "Unable to save the fraud alert review.",
        });
      }
    },
);


/* ============================================================
        UTILITY BILL MANAGEMENT AND PAYMENT
        ============================================================ */

const UTILITY_BILL_TYPES = [
  "electricity",
  "water",
  "garbage",
];

/**
 * Converts a bill document to JSON-safe data.
 *
 * @param {FirebaseFirestore.QueryDocumentSnapshot} doc - The bill document.
 * @return {Object} The serialized utility bill.
 */
function serializeUtilityBill(doc) {
  const data = doc.data();

  return {
    id: doc.id,
    customerId: data.customerId || "",
    billType: data.billType || "",
    amountDue: Number(data.amountDue || 0),
    status: data.status || "unpaid",
    createdAt: data.createdAt &&
            typeof data.createdAt.toDate === "function" ?
            data.createdAt.toDate().toISOString() : null,
    paidAt: data.paidAt &&
            typeof data.paidAt.toDate === "function" ?
            data.paidAt.toDate().toISOString() : null,
    paidBy: data.paidBy || null,
  };
}

exports.utilityBillsApi = onRequest(
    {maxInstances: 5},
    async (req, res) => {
      setOtpCors(req, res);

      if (req.method === "OPTIONS") {
        return res.status(204).send("");
      }

      if (req.method !== "POST") {
        return res.status(405).json({
          success: false,
          message: "Only POST requests are allowed.",
        });
      }

      try {
        const user = await requireOtpUser(req);
        const body = req.body || {};
        const action = body.action;

        const db = admin.firestore();
        const bills = db.collection("utility_bills");

        // ------------------------------------------------------
        // CREATE, LIST, OR EDIT BILLS: ADMIN ONLY
        // ------------------------------------------------------

        if (["create", "list", "update"].includes(action)) {
          const decoded = await admin.auth().verifyIdToken(
              req.get("Authorization").substring(7),
          );

          if (decoded.admin !== true) {
            return res.status(403).json({
              success: false,
              message: "Admin access required.",
            });
          }

          if (action === "create") {
            const customerId = String(
                body.customerId || "",
            ).trim();

            const billType = String(
                body.billType || "",
            ).toLowerCase();

            const amount = Number(body.amountDue);

            if (
              !/^[A-Za-z0-9_-]{2,50}$/.test(customerId) ||
                    !UTILITY_BILL_TYPES.includes(billType) ||
                    !Number.isFinite(amount) ||
                    amount <= 0 ||
                    amount > 50000
            ) {
              return res.status(400).json({
                success: false,
                message:
                        "Enter a valid customer ID, bill type, and amount.",
              });
            }

            const billRef = bills.doc();

            await billRef.create({
              customerId: customerId,
              billType: billType,
              amountDue: Math.round(amount * 100) / 100,
              status: "unpaid",
              createdBy: user.uid,
              createdAt:
                      admin.firestore.FieldValue.serverTimestamp(),
              paidBy: null,
              paidAt: null,
            });

            return res.status(201).json({
              success: true,
              message: "Utility bill created.",
              billId: billRef.id,
            });
          }

          if (action === "list") {
            const snapshot = await bills
                .orderBy("createdAt", "desc")
                .limit(100)
                .get();

            return res.status(200).json({
              success: true,
              bills: snapshot.docs.map(serializeUtilityBill),
            });
          }

          if (action === "update") {
            const billId = String(body.billId || "");
            const customerId = String(
                body.customerId || "",
            ).trim();
            const billType = String(
                body.billType || "",
            ).toLowerCase();
            const amount = Number(body.amountDue);

            if (
              !billId ||
                    !/^[A-Za-z0-9_-]{2,50}$/.test(customerId) ||
                    !UTILITY_BILL_TYPES.includes(billType) ||
                    !Number.isFinite(amount) ||
                    amount <= 0 ||
                    amount > 50000
            ) {
              return res.status(400).json({
                success: false,
                message: "Invalid bill details.",
              });
            }

            const billRef = bills.doc(billId);

            const updated = await db.runTransaction(
                async (tx) => {
                  const billDoc = await tx.get(billRef);

                  if (!billDoc.exists) {
                    return "NOT_FOUND";
                  }

                  if (billDoc.data().status !== "unpaid") {
                    return "ALREADY_PAID";
                  }

                  tx.update(billRef, {
                    customerId: customerId,
                    billType: billType,
                    amountDue: Math.round(amount * 100) / 100,
                    updatedAt:
                            admin.firestore.FieldValue.serverTimestamp(),
                    updatedBy: user.uid,
                  });

                  return "UPDATED";
                },
            );

            if (updated === "NOT_FOUND") {
              return res.status(404).json({
                success: false,
                message: "Bill not found.",
              });
            }

            if (updated === "ALREADY_PAID") {
              return res.status(409).json({
                success: false,
                message: "Paid bills cannot be edited.",
              });
            }

            return res.status(200).json({
              success: true,
              message: "Bill updated.",
            });
          }
        }

        // ------------------------------------------------------
        // CUSTOMER LOOKUP: UNPAID UTILITY BILLS ONLY
        // ------------------------------------------------------

        if (action === "lookup") {
          const customerId = String(
              body.customerId || "",
          ).trim();

          if (!/^[A-Za-z0-9_-]{2,50}$/.test(customerId)) {
            return res.status(400).json({
              success: false,
              message: "Enter a valid customer ID.",
            });
          }

          let query = bills
              .where("customerId", "==", customerId)
              .where("status", "==", "unpaid");

          if (body.billType) {
            const billType = String(body.billType).toLowerCase();

            if (!UTILITY_BILL_TYPES.includes(billType)) {
              return res.status(400).json({
                success: false,
                message: "Invalid bill type.",
              });
            }

            query = query.where("billType", "==", billType);
          }

          const snapshot = await query.limit(20).get();

          return res.status(200).json({
            success: true,
            bills: snapshot.docs.map(serializeUtilityBill),
          });
        }

        // ------------------------------------------------------
        // PAY BILL: WALLET, BILL, AND TRANSACTION ATOMICALLY
        // ------------------------------------------------------

        if (action === "pay") {
          const billId = String(body.billId || "");

          if (
            !billId ||
                  billId.includes("/") ||
                  billId.length > 200
          ) {
            return res.status(400).json({
              success: false,
              message: "Invalid bill ID.",
            });
          }

          const billRef = bills.doc(billId);
          const walletRef = db.collection("wallets").doc(user.uid);
          const transactionRef = db.collection("transactions").doc(
              `TX-BILL-${crypto.randomUUID()}`,
          );

          const paymentResult = await db.runTransaction(
              async (tx) => {
                // Read every document before writing.
                const billDoc = await tx.get(billRef);
                const walletDoc = await tx.get(walletRef);

                if (!billDoc.exists) {
                  return {code: "NOT_FOUND"};
                }

                const bill = billDoc.data();

                if (bill.status !== "unpaid") {
                  return {code: "ALREADY_PAID"};
                }

                if (!walletDoc.exists) {
                  return {code: "NO_WALLET"};
                }

                const amount = Number(bill.amountDue);
                const wallet = walletDoc.data();
                const balance = Number(wallet.balance);

                if (
                  !Number.isFinite(amount) ||
                        amount <= 0 ||
                        !Number.isFinite(balance)
                ) {
                  return {code: "INVALID_DATA"};
                }

                if (balance < amount) {
                  return {code: "INSUFFICIENT_BALANCE"};
                }

                const newBalance =
                        Math.round((balance - amount) * 100) / 100;

                const billTitle =
                        `${bill.billType.charAt(0).toUpperCase()}` +
                        `${bill.billType.slice(1)} Bill Payment`;

                tx.update(walletRef, {
                  balance: newBalance,
                });

                tx.update(billRef, {
                  status: "paid",
                  paidBy: user.uid,
                  paidAt:
                          admin.firestore.FieldValue.serverTimestamp(),
                  paidAmount: amount,
                });

                tx.create(transactionRef, {
                  userId: user.uid,
                  walletId: wallet.walletId || "",
                  title: billTitle,
                  amount: -amount,
                  type: "Expense",
                  method: "Utility Bill Payment",
                  status: "Completed",
                  billId: billId,
                  customerId: bill.customerId,
                  billType: bill.billType,
                  date:
                          admin.firestore.FieldValue.serverTimestamp(),
                });

                return {
                  code: "PAID",
                  amount: amount,
                  newBalance: newBalance,
                  transactionId: transactionRef.id,
                };
              },
          );

          if (paymentResult.code !== "PAID") {
            const errors = {
              NOT_FOUND: [404, "Bill not found."],
              ALREADY_PAID: [409, "This bill has already been paid."],
              NO_WALLET: [404, "Wallet not found."],
              INVALID_DATA: [400, "Invalid bill or wallet data."],
              INSUFFICIENT_BALANCE: [
                400,
                "Insufficient wallet balance.",
              ],
            };

            const error = errors[paymentResult.code] ||
                    [400, "Unable to process payment."];

            return res.status(error[0]).json({
              success: false,
              message: error[1],
            });
          }

          return res.status(200).json({
            success: true,
            message: "Bill payment completed.",
            amount: paymentResult.amount,
            balance: paymentResult.newBalance,
            transactionId: paymentResult.transactionId,
          });
        }

        return res.status(400).json({
          success: false,
          message: "Unknown action.",
        });
      } catch (error) {
        if (
          error.message === "UNAUTHENTICATED" ||
                error.message === "INVALID_ACCOUNT" ||
                error.code === "auth/argument-error" ||
                error.code === "auth/id-token-expired" ||
                error.code === "auth/invalid-id-token"
        ) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        console.error("Utility bill API error:", error.message);

        return res.status(500).json({
          success: false,
          message: "Unable to process utility bill request.",
        });
      }
    },
);


// ============================================================
// CREATE BUSINESS
// ============================================================

exports.createBusiness = onRequest(
    {maxInstances: 5},
    async (req, res) => {
      if (handleOtpMethod(req, res)) {
        return;
      }

      try {
        // Verify the signed-in user.
        const user = await requireOtpUser(req);

        const requestBody = req.body || {};

        const businessName =
          typeof requestBody.businessName === "string" ?
            requestBody.businessName.trim() :
            "";

        if (
          businessName.length < 2 ||
          businessName.length > 100
        ) {
          return res.status(400).json({
            success: false,
            message: "Business name must be 2 to 100 characters.",
          });
        }

        const db = admin.firestore();

        // Use the Boss UID as the business ID.
        // This enforces one business per Boss account.
        const businessId = user.uid;

        const businessRef = db.collection("businesses").doc(businessId);
        const businessWalletRef =
          db.collection("businessWallets").doc(businessId);
        const approvalRef = db.collection("bossApprovals").doc(user.uid);

        const result = await db.runTransaction(async (tx) => {
          const approvalDoc = await tx.get(approvalRef);
          const existingBusiness = await tx.get(businessRef);
          const existingBusinessWallet = await tx.get(businessWalletRef);

          if (
            !approvalDoc.exists ||
              approvalDoc.data().status !== "approved"
          ) {
            return "NOT_APPROVED";
          }

          if (existingBusiness.exists || existingBusinessWallet.exists) {
            return "ALREADY_EXISTS";
          }


          tx.create(businessRef, {
            businessId: businessId,
            businessName: businessName,
            ownerId: user.uid,
            ownerEmail: user.email,
            status: "active",
            currency: "USD",
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          });

          tx.create(businessWalletRef, {
            businessId: businessId,
            ownerId: user.uid,
            balance: 0,
            currency: "USD",
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          });

          return "CREATED";
        });

        if (result === "NOT_APPROVED") {
          return res.status(403).json({
            success: false,
            message: "Admin approval is required before creating a business.",
          });
        }

        if (result === "ALREADY_EXISTS") {
          return res.status(409).json({
            success: false,
            message: "This account already has a business.",
          });
        }

        return res.status(201).json({
          success: true,
          message: "Business created successfully.",
          businessId: businessId,
          businessName: businessName,
        });
      } catch (error) {
        if (
          error.message === "UNAUTHENTICATED" ||
          error.message === "INVALID_ACCOUNT" ||
          error.code === "auth/argument-error" ||
          error.code === "auth/id-token-expired" ||
          error.code === "auth/invalid-id-token" ||
          error.code === "auth/user-disabled"
        ) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        console.error("Create business failed:", error.message);

        return res.status(500).json({
          success: false,
          message: "Unable to create business.",
        });
      }
    },
);

// ============================================================
// GET MY BUSINESS
// ============================================================

exports.getMyBusiness = onRequest(
    {maxInstances: 5},
    async (req, res) => {
      if (handleOtpMethod(req, res)) {
        return;
      }

      try {
        const user = await requireOtpUser(req);
        const db = admin.firestore();

        const businessDoc = await db
            .collection("businesses")
            .doc(user.uid)
            .get();

        if (!businessDoc.exists) {
          return res.status(200).json({
            success: true,
            exists: false,
          });
        }

        const business = businessDoc.data();

        return res.status(200).json({
          success: true,
          exists: true,
          businessId: business.businessId,
          businessName: business.businessName,
          status: business.status,
        });
      } catch (error) {
        if (
          error.message === "UNAUTHENTICATED" ||
              error.message === "INVALID_ACCOUNT" ||
              error.code === "auth/argument-error" ||
              error.code === "auth/id-token-expired" ||
              error.code === "auth/invalid-id-token" ||
              error.code === "auth/user-disabled"
        ) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        console.error("Get my business failed:", error.message);

        return res.status(500).json({
          success: false,
          message: "Unable to retrieve business information.",
        });
      }
    },
);


// ============================================================
// REQUEST BOSS ACCESS
// ============================================================

exports.requestBossAccess = onRequest(
    {maxInstances: 5},
    async (req, res) => {
      if (handleOtpMethod(req, res)) {
        return;
      }

      try {
        const user = await requireOtpUser(req);
        const db = admin.firestore();

        const requestRef = db.collection("bossRequests").doc(user.uid);
        const approvalRef = db.collection("bossApprovals").doc(user.uid);
        const businessRef = db.collection("businesses").doc(user.uid);

        const result = await db.runTransaction(async (tx) => {
          const requestDoc = await tx.get(requestRef);
          const approvalDoc = await tx.get(approvalRef);
          const businessDoc = await tx.get(businessRef);

          if (approvalDoc.exists || businessDoc.exists) {
            return "ALREADY_APPROVED";
          }

          if (
            requestDoc.exists &&
            requestDoc.data().status === "pending"
          ) {
            return "ALREADY_PENDING";
          }

          tx.set(requestRef, {
            userId: user.uid,
            email: user.email,
            status: "pending",
            requestedAt: admin.firestore.FieldValue.serverTimestamp(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
            reviewedAt: null,
            reviewedBy: null,
            reviewNotes: "",
          });

          return "SUBMITTED";
        });

        if (result === "ALREADY_APPROVED") {
          return res.status(409).json({
            success: false,
            message: "This account already has Boss access or a business.",
          });
        }

        if (result === "ALREADY_PENDING") {
          return res.status(409).json({
            success: false,
            message: "Your Boss access request is already pending.",
          });
        }

        return res.status(201).json({
          success: true,
          message: "Boss access request submitted successfully.",
          status: "pending",
        });
      } catch (error) {
        if (isOtpAuthError(error)) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        console.error("Boss access request failed:", error.message);

        return res.status(500).json({
          success: false,
          message: "Unable to submit Boss access request.",
        });
      }
    },
);


// ============================================================
// REVIEW BOSS ACCESS REQUEST
// ============================================================

exports.reviewBossRequest = onRequest(
    {maxInstances: 5},
    async (req, res) => {
      if (handleOtpMethod(req, res)) {
        return;
      }

      try {
        const reviewer = await requireAdminUser(req);
        const body = req.body || {};

        const requestId = body.requestId;
        const decision = body.decision;
        const reviewNotes = body.reviewNotes === undefined ?
            "" :
            body.reviewNotes;

        if (
          typeof requestId !== "string" ||
          requestId.trim().length < 1 ||
          requestId.length > 200 ||
          requestId.includes("/")
        ) {
          return res.status(400).json({
            success: false,
            message: "Invalid Boss request ID.",
          });
        }

        if (!["approved", "rejected"].includes(decision)) {
          return res.status(400).json({
            success: false,
            message: "Decision must be approved or rejected.",
          });
        }

        if (
          typeof reviewNotes !== "string" ||
          reviewNotes.length > 2000
        ) {
          return res.status(400).json({
            success: false,
            message: "Review notes must be at most 2,000 characters.",
          });
        }

        const db = admin.firestore();
        const requestRef = db.collection("bossRequests").doc(requestId);
        const approvalRef = db.collection("bossApprovals").doc(requestId);
        const businessRef = db.collection("businesses").doc(requestId);

        const result = await db.runTransaction(async (tx) => {
          const requestDoc = await tx.get(requestRef);
          const approvalDoc = await tx.get(approvalRef);
          const businessDoc = await tx.get(businessRef);

          if (!requestDoc.exists) {
            return "NOT_FOUND";
          }

          if (requestDoc.data().status !== "pending") {
            return "NOT_PENDING";
          }

          if (decision === "approved" && businessDoc.exists) {
            return "BUSINESS_EXISTS";
          }

          tx.update(requestRef, {
            status: decision,
            reviewedBy: {
              uid: reviewer.uid,
              email: reviewer.email,
            },
            reviewedAt: admin.firestore.FieldValue.serverTimestamp(),
            reviewNotes: reviewNotes.trim(),
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          });

          if (decision === "approved") {
            tx.set(approvalRef, {
              userId: requestId,
              status: "approved",
              approvedBy: {
                uid: reviewer.uid,
                email: reviewer.email,
              },
              approvedAt: admin.firestore.FieldValue.serverTimestamp(),
            });
          } else if (approvalDoc.exists) {
            tx.delete(approvalRef);
          }

          return "SAVED";
        });

        if (result === "NOT_FOUND") {
          return res.status(404).json({
            success: false,
            message: "Boss access request not found.",
          });
        }

        if (result === "NOT_PENDING") {
          return res.status(409).json({
            success: false,
            message: "This request has already been reviewed.",
          });
        }

        if (result === "BUSINESS_EXISTS") {
          return res.status(409).json({
            success: false,
            message: "This account already has a business.",
          });
        }

        return res.status(200).json({
          success: true,
          message: "Boss access request reviewed successfully.",
          requestId: requestId,
          status: decision,
        });
      } catch (error) {
        if (isOtpAuthError(error)) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        if (error.message === "ADMIN_REQUIRED") {
          return res.status(403).json({
            success: false,
            message: "Admin access required.",
          });
        }

        if (error.message === "INVALID_ACCOUNT") {
          return res.status(403).json({
            success: false,
            message: "This account cannot access the admin API.",
          });
        }

        console.error("reviewBossRequest failed:", error);

        return res.status(500).json({
          success: false,
          message: "Unable to review Boss access request.",
        });
      }
    },
);


/**
 * Admin-only update of a user's editable profile fields.
 * Updates fullName and phone in users/{uid}.
 */
exports.updateUserProfile = onRequest(
    {maxInstances: 5},
    async (req, res) => {
      setOtpCors(req, res);

      if (req.method === "OPTIONS") {
        return res.status(204).send("");
      }

      if (req.method !== "POST") {
        return res.status(405).json({
          success: false,
          message: "Only POST requests are allowed.",
        });
      }

      try {
        await requireAdminUser(req);

        const body = req.body || {};
        const uid = body.uid;
        const fullName = body.fullName;
        const phone = body.phone;

        if (
          typeof uid !== "string" ||
          uid.trim().length < 1 ||
          uid.trim().length > 128
        ) {
          return res.status(400).json({
            success: false,
            message: "Invalid user ID.",
          });
        }

        if (
          typeof fullName !== "string" ||
          fullName.trim().length < 1 ||
          fullName.trim().length > 100
        ) {
          return res.status(400).json({
            success: false,
            message: "Full name must contain 1 to 100 characters.",
          });
        }

        if (
          typeof phone !== "string" ||
          phone.trim().length > 30
        ) {
          return res.status(400).json({
            success: false,
            message: "Phone number must not exceed 30 characters.",
          });
        }

        const userRef = admin.firestore()
            .collection("users")
            .doc(uid.trim());

        const userSnapshot = await userRef.get();

        if (!userSnapshot.exists) {
          return res.status(404).json({
            success: false,
            message: "User not found.",
          });
        }

        await userRef.update({
          fullName: fullName.trim(),
          phone: phone.trim(),
        });

        return res.status(200).json({
          success: true,
          message: "User profile updated successfully.",
        });
      } catch (error) {
        if (
          error.message === "UNAUTHENTICATED" ||
          error.code === "auth/argument-error" ||
          error.code === "auth/id-token-expired" ||
          error.code === "auth/invalid-id-token"
        ) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        if (error.message === "ADMIN_REQUIRED") {
          return res.status(403).json({
            success: false,
            message: "Admin access required.",
          });
        }

        if (error.message === "INVALID_ACCOUNT") {
          return res.status(403).json({
            success: false,
            message: "This account cannot access the admin API.",
          });
        }

        console.error("updateUserProfile failed:", error);

        return res.status(500).json({
          success: false,
          message: "Unable to update user profile.",
        });
      }
    },
);



