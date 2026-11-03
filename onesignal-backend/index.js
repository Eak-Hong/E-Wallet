require("dotenv").config();

const express = require("express");
const cors = require("cors");

const {initializeApp, cert} = require("firebase-admin/app");

const {
  getFirestore,
  FieldValue,
  Timestamp,
} = require("firebase-admin/firestore");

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


    /**
     * Send a request-status push to one specific E-Wallet user.
     * Notification failures are logged and never thrown into wallet logic.
     */
    async function sendRequestStatusPush({
      userId,
      title,
      message,
      type,
      requestId,
    }) {
      try {
        if (!userId || !title || !message || !type || !requestId) {
          console.error("Request push skipped: required data missing.");
          return false;
        }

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
                en: title,
              },
              contents: {
                en: message,
              },
              data: {
                type: type,
                requestId: requestId,
              },
            }),
          },
        );

        const responseData = await response.json().catch(() => ({}));

        if (!response.ok) {
          console.error(
            "Request push failed:",
            response.status,
            JSON.stringify(responseData),
          );
          return false;
        }

        console.log("Request push accepted:", type, requestId);
        return true;
      } catch (error) {
        console.error(
          "Request push error:",
          error.code || error.message,
        );
        return false;
      }
    }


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


    app.post("/approve-add-money-request", async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({
          success: false,
          message: "Only POST requests are allowed.",
        });
      }

      try {
        // 1. Authenticate the caller and verify admin privileges.
        const authorization = req.get("Authorization") || "";
        const match = authorization.match(/^Bearer (.+)$/);

        if (!match) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        let decoded;

        try {
          decoded = await auth.verifyIdToken(match[1]);
        } catch (error) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        if (decoded.admin !== true) {
          return res.status(403).json({
            success: false,
            message: "Admin access required.",
          });
        }

        const reviewerAccount = await auth.getUser(decoded.uid);

        if (reviewerAccount.disabled || !reviewerAccount.email) {
          return res.status(403).json({
            success: false,
            message: "This account cannot access the admin API.",
          });
        }

        const reviewer = {
          uid: reviewerAccount.uid,
          email: reviewerAccount.email,
        };

        // 2. Validate the request ID.
        const body = req.body || {};
        const rawRequestId = body.requestId;

        if (
          typeof rawRequestId !== "string" ||
          rawRequestId.trim().length < 1 ||
          rawRequestId.length > 200 ||
          rawRequestId.includes("/")
        ) {
          return res.status(400).json({
            success: false,
            message: "Invalid Add Money request ID.",
          });
        }

        const requestId = rawRequestId.trim();
        const requestRef = db.collection("transactions").doc(requestId);

        // Cambodia uses UTC+7.
        const now = new Date();
        const cambodiaNow = new Date(
          now.getTime() + 7 * 60 * 60 * 1000
        );

        const today = [
          cambodiaNow.getUTCFullYear(),
          String(cambodiaNow.getUTCMonth() + 1).padStart(2, "0"),
          String(cambodiaNow.getUTCDate()).padStart(2, "0"),
        ].join("-");

        const todayStartUtc = new Date(
          Date.UTC(
            cambodiaNow.getUTCFullYear(),
            cambodiaNow.getUTCMonth(),
            cambodiaNow.getUTCDate()
          ) - 7 * 60 * 60 * 1000
        );

        const tomorrowStartUtc = new Date(
          todayStartUtc.getTime() + 24 * 60 * 60 * 1000
        );

        // 3. Approve and credit the wallet atomically.
        const result = await db.runTransaction(async (transaction) => {
          const requestDoc = await transaction.get(requestRef);

          if (!requestDoc.exists) {
            return { error: "NOT_FOUND" };
          }

          const request = requestDoc.data();

          if (
            request.requestType !== "add_money" ||
            request.requestStatus !== "pending" ||
            String(request.status || "").toLowerCase() !== "pending"
          ) {
            return { error: "NOT_PENDING" };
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
            return { error: "INVALID_REQUEST" };
          }

          const walletRef = db.collection("wallets").doc(userId);
          const walletDoc = await transaction.get(walletRef);

          if (!walletDoc.exists) {
            return { error: "WALLET_NOT_FOUND" };
          }

          const wallet = walletDoc.data();

          if (
            typeof wallet.walletId !== "string" ||
            wallet.walletId !== walletId
          ) {
            return { error: "WALLET_ID_MISMATCH" };
          }

          const balance = wallet.balance;

          if (
            typeof balance !== "number" ||
            !Number.isFinite(balance) ||
            balance < 0
          ) {
            return { error: "INVALID_BALANCE" };
          }

          const historyQuery = db
            .collection("transactions")
            .where("userId", "==", userId)
            .where("type", "==", "Income")
            .where(
              "date",
              ">=",
              Timestamp.fromDate(todayStartUtc)
            )
            .where(
              "date",
              "<",
              Timestamp.fromDate(tomorrowStartUtc)
            );

          const historySnapshot = await transaction.get(historyQuery);
          let historyTotal = 0;

          for (const doc of historySnapshot.docs) {
            const item = doc.data();

            if (
              String(item.status || "").toLowerCase() === "completed" &&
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

          const storedTotal =
            wallet.addMoneyDailyDate === today &&
            typeof wallet.addMoneyDailyTotal === "number" &&
            Number.isFinite(wallet.addMoneyDailyTotal)
              ? wallet.addMoneyDailyTotal
              : 0;

          const todayTotal = Math.max(storedTotal, historyTotal);

          if (todayTotal + amount > 50000) {
            return { error: "DAILY_LIMIT" };
          }

          // All transaction reads are complete before either write.
          transaction.set(
            walletRef,
            {
              balance: balance + amount,
              currency: "USD",
              addMoneyDailyDate: today,
              addMoneyDailyTotal: todayTotal + amount,
              updatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true }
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

          return {
            success: true,
            amount: amount,
            userId: userId,
          };
        });

        if (result.error) {
          const responses = {
            NOT_FOUND: [
              404,
              "Add Money request not found.",
            ],
            NOT_PENDING: [
              409,
              "This request is no longer pending.",
            ],
            INVALID_REQUEST: [
              400,
              "Invalid Add Money request data.",
            ],
            WALLET_NOT_FOUND: [
              404,
              "Wallet not found.",
            ],
            WALLET_ID_MISMATCH: [
              409,
              "The request wallet ID does not match the user's wallet.",
            ],
            INVALID_BALANCE: [
              409,
              "Wallet balance is invalid.",
            ],
            DAILY_LIMIT: [
              409,
              "The daily Add Money limit would be exceeded.",
            ],
          };

          const [statusCode, message] = responses[result.error] || [
            400,
            "Unable to approve request.",
          ];

          return res.status(statusCode).json({
            success: false,
            message: message,
          });
        }


        const notificationSent = await sendRequestStatusPush({
          userId: result.userId,
          title: "Add Money Approved",
          message:
            `Your Add Money request of $${result.amount.toFixed(2)} has been approved.`,
          type: "add_money_approved",
          requestId: requestId,
        });

        return res.status(200).json({
          success: true,
          message: "Add Money request approved.",
          requestId: requestId,
          amount: result.amount,
          notificationSent: notificationSent,
        });

      } catch (error) {
        console.error(
          "approve-add-money-request failed:",
          error.code || error.message
        );

        return res.status(500).json({
          success: false,
          message: "Unable to approve Add Money request.",
        });
      }
    });


/**
 * Authenticate an enabled Firebase admin.
 * Used only by the withdrawal approval/rejection routes.
 */
async function authenticateWithdrawalAdmin(req, res) {
  const authorization = req.get("Authorization") || "";
  const match = authorization.match(/^Bearer (.+)$/);

  if (!match) {
    res.status(401).json({
      success: false,
      message: "Authentication required.",
    });
    return null;
  }

  let decoded;

  try {
    decoded = await auth.verifyIdToken(match[1]);
  } catch (error) {
    res.status(401).json({
      success: false,
      message: "Authentication required.",
    });
    return null;
  }

  if (decoded.admin !== true) {
    res.status(403).json({
      success: false,
      message: "Admin access required.",
    });
    return null;
  }

  const account = await auth.getUser(decoded.uid);

  if (account.disabled || !account.email) {
    res.status(403).json({
      success: false,
      message: "This account cannot access the admin API.",
    });
    return null;
  }

  return {
    uid: account.uid,
    email: account.email,
  };
}


    /**
     * Reject a pending Add Money request.
     * No wallet balance changes are made because the request
     * has not been approved or credited.
     */
    app.post("/reject-add-money-request", async (req, res) => {
      try {
        const reviewer = await authenticateWithdrawalAdmin(req, res);
        if (!reviewer) return;

        const rawRequestId = req.body?.requestId;

          if (
            typeof rawRequestId !== "string" ||
            rawRequestId.trim().length < 1 ||
            rawRequestId.length > 200 ||
            rawRequestId.includes("/")
          ) {
            return res.status(400).json({
              success: false,
              message: "A valid request ID is required.",
            });
          }

          const requestId = rawRequestId.trim();

        const requestRef = db.collection("transactions").doc(requestId);

        const result = await db.runTransaction(async (transaction) => {
          const requestSnapshot = await transaction.get(requestRef);

          if (!requestSnapshot.exists) {
            return { error: "REQUEST_NOT_FOUND" };
          }

          const request = requestSnapshot.data();

          if (
            request.requestType !== "add_money" ||
            request.requestStatus !== "pending" ||
            String(request.status || "").toLowerCase() !== "pending"
          ) {
            return { error: "REQUEST_NOT_PENDING" };
          }

          if (
            typeof request.userId !== "string" ||
            !request.userId.trim() ||
            typeof request.amount !== "number" ||
            !Number.isFinite(request.amount) ||
            request.amount <= 0
          ) {
            return { error: "INVALID_REQUEST_DATA" };
          }

          transaction.update(requestRef, {
            status: "rejected",
            requestStatus: "rejected",
            rejectedBy: reviewer.uid,
            rejectedAt: FieldValue.serverTimestamp(),
          });

          return {
            success: true,
            userId: request.userId,
            amount: request.amount,
          };
        });

        if (result.error) {
          const errors = {
            REQUEST_NOT_FOUND: [404, "Request not found."],
            REQUEST_NOT_PENDING: [
              409,
              "Only pending Add Money requests can be rejected.",
            ],
            INVALID_REQUEST_DATA: [
              400,
              "The Add Money request data is invalid.",
            ],
          };

          const [statusCode, message] = errors[result.error] || [
            400,
            "Unable to reject Add Money request.",
          ];

          return res.status(statusCode).json({
            success: false,
            message,
          });
        }

        const notificationSent = await sendRequestStatusPush({
          userId: result.userId,
          title: "Add Money Rejected",
          message:
            `Your Add Money request of $${result.amount.toFixed(2)} has been rejected.`,
          type: "add_money_rejected",
          requestId,
        });

        return res.status(200).json({
          success: true,
          message: "Add Money request rejected.",
          requestId,
          notificationSent,
        });
      } catch (error) {
        console.error(
          "reject-add-money-request failed:",
          error.code || error.message,
        );

        return res.status(500).json({
          success: false,
          message: "Unable to reject Add Money request.",
        });
      }
    });


/**
 * Calculate today's date and UTC boundaries using Cambodia UTC+7.
 */
function getCambodiaDayBounds() {
  const now = new Date();
  const cambodiaNow = new Date(now.getTime() + 7 * 60 * 60 * 1000);

  const today = [
    cambodiaNow.getUTCFullYear(),
    String(cambodiaNow.getUTCMonth() + 1).padStart(2, "0"),
    String(cambodiaNow.getUTCDate()).padStart(2, "0"),
  ].join("-");

  const start = new Date(
    Date.UTC(
      cambodiaNow.getUTCFullYear(),
      cambodiaNow.getUTCMonth(),
      cambodiaNow.getUTCDate(),
    ) - 7 * 60 * 60 * 1000,
  );

  return {
    today,
    start,
    tomorrow: new Date(start.getTime() + 24 * 60 * 60 * 1000),
  };
}

  /**
   * Validate a real calendar date in YYYY-MM-DD format.
   */
  function isValidReservationDate(value) {
    if (
      typeof value !== "string" ||
      !/^\d{4}-\d{2}-\d{2}$/.test(value)
    ) {
      return false;
    }

    const parsed = new Date(`${value}T00:00:00.000Z`);

    return (
      Number.isFinite(parsed.getTime()) &&
      parsed.toISOString().slice(0, 10) === value
    );
  }

/**
 * Send a withdrawal-approved push using separate claim fields.
 * Notification failures never reverse a completed withdrawal.
 */
async function sendWithdrawalApprovedNotification(
  requestId,
  userId,
  amount,
) {
  const requestRef = db.collection("transactions").doc(requestId);
  let claimed = false;

  try {
    const claimResult = await db.runTransaction(async (tx) => {
      const requestDoc = await tx.get(requestRef);

      if (!requestDoc.exists) {
        return "missing";
      }

      const request = requestDoc.data() || {};

      if (
        request.requestType !== "withdraw_money" ||
        String(request.status || "").toLowerCase() !== "completed" ||
        request.userId !== userId
      ) {
        return "not_approved";
      }

      if (request.withdrawalPushStatus === "sent") {
        return "sent";
      }

      const claimedAt = request.withdrawalPushClaimedAt;
      const claimedMillis =
        claimedAt && typeof claimedAt.toMillis === "function"
          ? claimedAt.toMillis()
          : 0;

      const staleBefore = Date.now() - 2 * 60 * 1000;

      if (
        request.withdrawalPushStatus === "sending" &&
        claimedMillis > staleBefore
      ) {
        return "in_progress";
      }

      tx.update(requestRef, {
        withdrawalPushStatus: "sending",
        withdrawalPushClaimedAt: FieldValue.serverTimestamp(),
      });

      return "claimed";
    });

    if (claimResult !== "claimed") {
      return claimResult;
    }

    claimed = true;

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
            en: "Withdrawal Approved",
          },
          contents: {
            en: `Your withdrawal of $${amount.toFixed(2)} has been approved.`,
          },
          data: {
            type: "withdrawal_approved",
            transactionId: requestId,
          },
        }),
      },
    );

    const responseData = await response.json();

    if (!response.ok) {
      await requestRef.update({
        withdrawalPushStatus: "failed",
        withdrawalPushFailedAt: FieldValue.serverTimestamp(),
      });
      claimed = false;

      console.error(
        "Withdrawal approval push failed:",
        response.status,
        responseData,
      );

      return "failed";
    }

    await requestRef.update({
      withdrawalPushStatus: "sent",
      withdrawalPushSentAt: FieldValue.serverTimestamp(),
    });
    claimed = false;

    console.log(
      `Withdrawal approval push accepted for request ${requestId}.`,
    );

    return "sent";
  } catch (error) {
    console.error(
      "Withdrawal approval push error:",
      error.message,
    );

    if (claimed) {
      try {
        await requestRef.update({
          withdrawalPushStatus: "failed",
          withdrawalPushFailedAt: FieldValue.serverTimestamp(),
        });
      } catch (updateError) {
        console.error(
          "Unable to update withdrawal push status:",
          updateError.message,
        );
      }
    }

    return "failed";
  }
}

/**
 * Approve a pending withdrawal.
 *
 * New requests have already reserved (deducted) their funds at submission.
 * Legacy requests without fundsReserved are deducted at approval.
 */
app.post("/approve-withdraw-request", async (req, res) => {
  try {
    const reviewer = await authenticateWithdrawalAdmin(req, res);
    if (!reviewer) return;

    const rawRequestId = req.body?.requestId;

    if (
      typeof rawRequestId !== "string" ||
      !rawRequestId.trim() ||
      rawRequestId.length > 200 ||
      rawRequestId.includes("/")
    ) {
      return res.status(400).json({
        success: false,
        message: "Invalid withdrawal request ID.",
      });
    }

    const requestId = rawRequestId.trim();
    const requestRef = db.collection("transactions").doc(requestId);
    const { today, start, tomorrow } = getCambodiaDayBounds();

    const result = await db.runTransaction(async (tx) => {
      const requestDoc = await tx.get(requestRef);

      if (!requestDoc.exists) {
        return { error: "NOT_FOUND" };
      }

      const request = requestDoc.data() || {};

      if (request.requestType !== "withdraw_money") {
        return { error: "NOT_PENDING" };
      }

      // Safely recover an already-approved request without deducting again.
      if (
        request.requestStatus === "completed" &&
        String(request.status || "").toLowerCase() === "completed" &&
        request.approvedBy &&
        typeof request.userId === "string" &&
        request.userId.trim() &&
        typeof request.amount === "number" &&
        Number.isFinite(request.amount) &&
        request.amount < 0 &&
        Math.abs(request.amount) >= 1 &&
        Math.abs(request.amount) <= 50000
      ) {
        return {
          success: true,
          alreadyApproved: true,
          amount: Math.abs(request.amount),
          userId: request.userId,
        };
      }

      if (
        request.requestStatus !== "pending" ||
        String(request.status || "").toLowerCase() !== "pending"
      ) {
        return { error: "NOT_PENDING" };
      }

      const userId = request.userId;
      const walletId = request.walletId;
      const rawAmount = request.amount;

      const amount =
        typeof rawAmount === "number" &&
        Number.isFinite(rawAmount) &&
        rawAmount < 0
          ? Math.abs(rawAmount)
          : NaN;

      if (
        typeof userId !== "string" ||
        !userId.trim() ||
        typeof walletId !== "string" ||
        !walletId.trim() ||
        !Number.isFinite(amount) ||
        amount < 1 ||
        amount > 50000
      ) {
        return { error: "INVALID_REQUEST" };
      }

      const fundsReserved = request.fundsReserved === true;

      // Validate reservation metadata before reading or changing the wallet.
      if (fundsReserved) {
        if (
          typeof request.reservedAmount !== "number" ||
          !Number.isFinite(request.reservedAmount) ||
          request.reservedAmount !== amount ||
          !isValidReservationDate(request.reservedDate) ||
          request.reservedDate > today
        ) {
          return { error: "INVALID_REQUEST" };
        }
      }

      const walletRef = db.collection("wallets").doc(userId);
      const walletDoc = await tx.get(walletRef);

      if (!walletDoc.exists) {
        return { error: "WALLET_NOT_FOUND" };
      }

      const wallet = walletDoc.data() || {};

      if (wallet.walletId !== walletId) {
        return { error: "WALLET_ID_MISMATCH" };
      }

      const balance = wallet.balance;

      if (
        typeof balance !== "number" ||
        !Number.isFinite(balance) ||
        balance < 0
      ) {
        return { error: "INVALID_BALANCE" };
      }

      if (fundsReserved) {
        // The funds were deducted when this request was submitted.
        // Do not deduct them again during approval.

        // If this reservation was created on an earlier day, count it
        // against today's withdrawal limit when it is approved today.
        if (request.reservedDate !== today) {
          const historyQuery = db
            .collection("transactions")
            .where("userId", "==", userId)
            .where("type", "==", "Expense")
            .where("date", ">=", Timestamp.fromDate(start))
            .where("date", "<", Timestamp.fromDate(tomorrow));

          const historySnapshot = await tx.get(historyQuery);
          let historyTotal = 0;

          for (const doc of historySnapshot.docs) {
            const item = doc.data() || {};

            if (
              String(item.status || "").toLowerCase() === "completed" &&
              String(item.title || "").startsWith("Withdraw Money")
            ) {
              const itemAmount = item.amount;

              if (
                typeof itemAmount === "number" &&
                Number.isFinite(itemAmount)
              ) {
                historyTotal += Math.abs(itemAmount);
              }
            }
          }

          const storedTotal =
            wallet.withdrawDailyDate === today &&
            typeof wallet.withdrawDailyTotal === "number" &&
            Number.isFinite(wallet.withdrawDailyTotal) &&
            wallet.withdrawDailyTotal >= 0
              ? wallet.withdrawDailyTotal
              : 0;

          const todayTotal = Math.max(storedTotal, historyTotal);

          if (todayTotal + amount > 50000) {
            return { error: "DAILY_LIMIT" };
          }

          tx.set(
            walletRef,
            {
              withdrawDailyDate: today,
              withdrawDailyTotal: todayTotal + amount,
              updatedAt: FieldValue.serverTimestamp(),
            },
            { merge: true },
          );
        }
      } else {
        // Legacy requests did not reserve funds at submission.
        // Preserve the old approval-time deduction behavior.
        if (balance < amount) {
          return { error: "INSUFFICIENT_BALANCE" };
        }

        const historyQuery = db
          .collection("transactions")
          .where("userId", "==", userId)
          .where("type", "==", "Expense")
          .where("date", ">=", Timestamp.fromDate(start))
          .where("date", "<", Timestamp.fromDate(tomorrow));

        const historySnapshot = await tx.get(historyQuery);
        let historyTotal = 0;

        for (const doc of historySnapshot.docs) {
          const item = doc.data() || {};

          if (
            String(item.status || "").toLowerCase() === "completed" &&
            String(item.title || "").startsWith("Withdraw Money")
          ) {
            const itemAmount = item.amount;

            if (
              typeof itemAmount === "number" &&
              Number.isFinite(itemAmount)
            ) {
              historyTotal += Math.abs(itemAmount);
            }
          }
        }

        const storedTotal =
          wallet.withdrawDailyDate === today &&
          typeof wallet.withdrawDailyTotal === "number" &&
          Number.isFinite(wallet.withdrawDailyTotal) &&
          wallet.withdrawDailyTotal >= 0
            ? wallet.withdrawDailyTotal
            : 0;

        const todayTotal = Math.max(storedTotal, historyTotal);

        if (todayTotal + amount > 50000) {
          return { error: "DAILY_LIMIT" };
        }

        tx.set(
          walletRef,
          {
            balance: balance - amount,
            withdrawDailyDate: today,
            withdrawDailyTotal: todayTotal + amount,
            updatedAt: FieldValue.serverTimestamp(),
          },
          { merge: true },
        );
      }

      // Complete the request atomically with any required wallet changes.
      tx.update(requestRef, {
        status: "completed",
        requestStatus: "completed",
        approvedBy: {
          uid: reviewer.uid,
          email: reviewer.email,
        },
        approvedAt: FieldValue.serverTimestamp(),
      });

      return { success: true, amount, userId };
    });

    if (result.error) {
      const responses = {
        NOT_FOUND: [404, "Withdrawal request not found."],
        NOT_PENDING: [409, "This withdrawal request is no longer pending."],
        INVALID_REQUEST: [400, "Invalid withdrawal request data."],
        WALLET_NOT_FOUND: [404, "Wallet not found."],
        WALLET_ID_MISMATCH: [
          409,
          "The request wallet ID does not match the user's wallet.",
        ],
        INVALID_BALANCE: [409, "Wallet balance is invalid."],
        INSUFFICIENT_BALANCE: [
          409,
          "The wallet balance is insufficient for this withdrawal.",
        ],
        DAILY_LIMIT: [
          409,
          "The daily withdrawal limit would be exceeded.",
        ],
      };

      const [statusCode, message] = responses[result.error] || [
        400,
        "Unable to approve withdrawal request.",
      ];

      return res.status(statusCode).json({
        success: false,
        message,
      });
    }

    // Keep the existing approval push behavior.
    const notificationStatus = await sendWithdrawalApprovedNotification(
      requestId,
      result.userId,
      result.amount,
    );

    return res.status(200).json({
      success: true,
      message: "Withdrawal request approved.",
      requestId,
      amount: result.amount,
      userId: result.userId,
      notificationStatus,
    });
  } catch (error) {
    console.error(
      "approve-withdraw-request failed:",
      error.code || error.message,
    );

    return res.status(500).json({
      success: false,
      message: "Unable to approve withdrawal request.",
    });
  }
});

/**
 * Reject a pending withdrawal.
 *
 * New requests with fundsReserved are refunded atomically with rejection.
 * Legacy requests without fundsReserved are not refunded.
 */
app.post("/reject-withdraw-request", async (req, res) => {
  try {
    const reviewer = await authenticateWithdrawalAdmin(req, res);
    if (!reviewer) return;

    const rawRequestId = req.body?.requestId;

    if (
      typeof rawRequestId !== "string" ||
      !rawRequestId.trim() ||
      rawRequestId.length > 200 ||
      rawRequestId.includes("/")
    ) {
      return res.status(400).json({
        success: false,
        message: "Invalid withdrawal request ID.",
      });
    }

    const requestId = rawRequestId.trim();
    const requestRef = db.collection("transactions").doc(requestId);

    const result = await db.runTransaction(async (tx) => {
      const requestDoc = await tx.get(requestRef);

      if (!requestDoc.exists) {
        return { error: "NOT_FOUND" };
      }

      const request = requestDoc.data() || {};

      if (
        request.requestType !== "withdraw_money" ||
        request.requestStatus !== "pending" ||
        String(request.status || "").toLowerCase() !== "pending"
      ) {
        return { error: "NOT_PENDING" };
      }

      const fundsReserved = request.fundsReserved === true;

      if (fundsReserved) {
        const userId = request.userId;
        const walletId = request.walletId;
        const amount = Math.abs(request.amount);
        const today = getCambodiaDayBounds().today;

        // Validate all request metadata before reading or changing the wallet.
        if (
          typeof userId !== "string" ||
          !userId.trim() ||
          typeof walletId !== "string" ||
          !walletId.trim() ||
          typeof request.amount !== "number" ||
          !Number.isFinite(request.amount) ||
          request.amount >= 0 ||
          !Number.isFinite(amount) ||
          amount < 1 ||
          amount > 50000 ||
          typeof request.reservedAmount !== "number" ||
          !Number.isFinite(request.reservedAmount) ||
          request.reservedAmount !== amount ||
          !isValidReservationDate(request.reservedDate) ||
          request.reservedDate > today
        ) {
          return { error: "INVALID_REQUEST" };
        }

        const walletRef = db.collection("wallets").doc(userId.trim());
        const walletDoc = await tx.get(walletRef);

        if (!walletDoc.exists) {
          return { error: "WALLET_NOT_FOUND" };
        }

        const wallet = walletDoc.data() || {};

        if (wallet.walletId !== walletId) {
          return { error: "WALLET_ID_MISMATCH" };
        }

        const balance = wallet.balance;

        if (
          typeof balance !== "number" ||
          !Number.isFinite(balance) ||
          balance < 0
        ) {
          return { error: "INVALID_BALANCE" };
        }

        const walletUpdate = {
          balance: balance + amount,
          updatedAt: FieldValue.serverTimestamp(),
        };

        // Remove the rejected reservation from today's counter only.
        if (request.reservedDate === today) {
          if (wallet.withdrawDailyDate !== today) {
            return { error: "INVALID_DAILY_COUNTER" };
          }

          const currentDailyTotal = wallet.withdrawDailyTotal;

          if (
            typeof currentDailyTotal !== "number" ||
            !Number.isFinite(currentDailyTotal) ||
            currentDailyTotal < amount
          ) {
            return { error: "INVALID_DAILY_COUNTER" };
          }

          walletUpdate.withdrawDailyTotal = currentDailyTotal - amount;
        }

        // The refund and request rejection are committed together.
        tx.set(walletRef, walletUpdate, { merge: true });

        tx.update(requestRef, {
          status: "rejected",
          requestStatus: "rejected",
          rejectedBy: {
            uid: reviewer.uid,
            email: reviewer.email,
          },
          rejectedAt: FieldValue.serverTimestamp(),
        });

        return {
          success: true,
          refunded: true,
          amount: amount,
          userId: userId,
        };
      }

      // Legacy pending requests had no submission-time reservation.
      // Do not refund these, because their funds were not deducted yet.
      tx.update(requestRef, {
        status: "rejected",
        requestStatus: "rejected",
        rejectedBy: {
          uid: reviewer.uid,
          email: reviewer.email,
        },
        rejectedAt: FieldValue.serverTimestamp(),
      });

      return {
        success: true,
        refunded: false,
        amount: null,
        userId: request.userId,
      };
    });

    const responses = {
      NOT_FOUND: [404, "Withdrawal request not found."],
      NOT_PENDING: [409, "This withdrawal request is no longer pending."],
      INVALID_REQUEST: [400, "Invalid withdrawal request data."],
      WALLET_NOT_FOUND: [404, "Wallet not found."],
      WALLET_ID_MISMATCH: [
        409,
        "The request wallet ID does not match the user's wallet.",
      ],
      INVALID_BALANCE: [409, "Wallet balance is invalid."],
      INVALID_DAILY_COUNTER: [
        409,
        "The wallet's daily withdrawal counter is inconsistent. No refund was made.",
      ],
    };

    if (result.error) {
      const [statusCode, message] = responses[result.error] || [
        400,
        "Unable to reject withdrawal request.",
      ];

      return res.status(statusCode).json({
        success: false,
        message,
      });
    }


      const notificationSent = await sendRequestStatusPush({
        userId: result.userId,
        title: "Withdrawal Rejected",
        message: "Your withdrawal request has been rejected.",
        type: "withdrawal_rejected",
        requestId: requestId,
      });

      return res.status(200).json({
        success: true,
        message: "Withdrawal request rejected.",
        requestId,
        refunded: result.refunded,
        amount: result.amount,
        notificationSent: notificationSent,
      });

  } catch (error) {
    console.error(
      "reject-withdraw-request failed:",
      error.code || error.message,
    );

    return res.status(500).json({
      success: false,
      message: "Unable to reject withdrawal request.",
    });
  }
});


    app.post("/send-request-submitted-notification", async (req, res) => {
      try {
        // Authenticate the signed-in user.
        const authHeader = req.get("Authorization") || "";
        const match = authHeader.match(/^Bearer (.+)$/);

        if (!match) {
          return res.status(401).json({
            success: false,
            message: "Authentication required.",
          });
        }

        const decoded = await auth.verifyIdToken(match[1]);
        const userId = decoded.uid;

        const requestId = String(req.body?.requestId || "").trim();
        const requestType = String(req.body?.requestType || "")
          .trim()
          .toLowerCase();

        if (
          !requestId ||
          requestId.includes("/") ||
          requestId.length > 200 ||
          !["add_money", "withdraw_money"].includes(requestType)
        ) {
          return res.status(400).json({
            success: false,
            message: "Valid request ID and request type are required.",
          });
        }

        // Read the saved request.
        const requestRef = db.collection("transactions").doc(requestId);
        const requestDoc = await requestRef.get();

        if (!requestDoc.exists) {
          return res.status(404).json({
            success: false,
            message: "Request not found.",
          });
        }

        const request = requestDoc.data() || {};

        // Users may only notify themselves about their own requests.
        if (request.userId !== userId) {
          return res.status(403).json({
            success: false,
            message: "You cannot notify another user's request.",
          });
        }

        if (
          String(request.requestType || "").toLowerCase() !== requestType ||
          String(request.status || "").toLowerCase() !== "pending" ||
          String(request.requestStatus || "").toLowerCase() !== "pending"
        ) {
          return res.status(409).json({
            success: false,
            message: "The request is not pending or its type does not match.",
          });
        }

        let title;
        let message;
        let notificationType;

        if (requestType === "add_money") {
          title = "Add Money pending";
          message = "Your add money request has been submitted.";
          notificationType = "add_money_request_submitted";
        } else {
          title = "Withdraw Money pending";
          message = "Your withdraw money request has been submitted.";
          notificationType = "withdraw_money_request_submitted";
        }

        const notificationSent = await sendRequestStatusPush({
          userId,
          title,
          message,
          type: notificationType,
          requestId,
        });

        return res.status(200).json({
          success: true,
          notificationSent,
          message: notificationSent
            ? "Request submission notification sent to OneSignal."
            : "Request saved, but notification was not confirmed.",
        });
      } catch (error) {
        console.error(
          "send-request-submitted-notification failed:",
          error.code || error.message,
        );

        return res.status(500).json({
          success: false,
          message: "Unable to send request submission notification.",
        });
      }
    });

/**
 * Send Business QR payment notifications to:
 * - The Boss (business owner)
 * - The staff member who processed the payment
 *
 * The customer can only trigger a notification for their own
 * completed Business QR payment.
 */
app.post("/send-business-payment-notification", async (req, res) => {
  let paymentRef;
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

    const customerUid = decodedToken.uid;

    const paymentId = String(
      req.body?.paymentId || "",
    ).trim();

    if (
      !paymentId ||
      paymentId.includes("/") ||
      paymentId.length > 200
    ) {
      return res.status(400).json({
        success: false,
        message: "Valid payment ID is required.",
      });
    }

    // 2. Read the saved Business QR payment.
    paymentRef = db
      .collection("businessTransactions")
      .doc(paymentId);

    const paymentDoc = await paymentRef.get();

    if (!paymentDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Business payment not found.",
      });
    }

    const payment = paymentDoc.data() || {};

    // The authenticated customer must own this payment.
    if (payment.customerId !== customerUid) {
      return res.status(403).json({
        success: false,
        message: "You cannot notify another customer's payment.",
      });
    }

    if (
      String(payment.status || "").toLowerCase() !== "completed" ||
      payment.type !== "business_payment" ||
      String(payment.paymentMethod || "").toLowerCase() !==
        "business qr payment"
    ) {
      return res.status(400).json({
        success: false,
        message: "This is not a completed Business QR payment.",
      });
    }

    // 3. Verify the business owner and seller information.
    const businessId = String(payment.businessId || "").trim();
    const ownerId = String(payment.ownerId || "").trim();
    const staffId = String(payment.staffId || "").trim();
    const amount = Number(payment.amount);

    if (
      !businessId ||
      !ownerId ||
      !staffId ||
      businessId.includes("/") ||
      ownerId.includes("/") ||
      staffId.includes("/") ||
      !Number.isFinite(amount) ||
      amount <= 0
    ) {
      return res.status(400).json({
        success: false,
        message: "Invalid business payment information.",
      });
    }

    const businessDoc = await db
      .collection("businesses")
      .doc(businessId)
      .get();

    if (
      !businessDoc.exists ||
      businessDoc.data()?.ownerId !== ownerId
    ) {
      return res.status(403).json({
        success: false,
        message: "Business owner could not be verified.",
      });
    }

    // A Boss who processes their own business payment has
    // staffId equal to businessId. Remove duplicate recipients.
    const recipientIds = [
      ...new Set([ownerId, staffId]),
    ];

    const businessName = String(
      payment.businessName || "your business",
    ).trim();

    const customerName = String(
      payment.customerName || "A customer",
    ).trim();

    const notificationTitle = "Business Payment Received";

    const notificationMessage =
      `${customerName} paid $${amount.toFixed(2)} ` +
      `to ${businessName}.`;

    // 4. Claim the payment to prevent duplicate notifications.
    const staleBefore = Date.now() - 2 * 60 * 1000;

    const alreadySent = await db.runTransaction(
      async (firestoreTransaction) => {
        const latestDoc = await firestoreTransaction.get(
          paymentRef,
        );

        if (!latestDoc.exists) {
          throw new Error("Business payment no longer exists.");
        }

        const latest = latestDoc.data() || {};

        if (
          latest.customerId !== customerUid ||
          String(latest.status || "").toLowerCase() !== "completed" ||
          latest.type !== "business_payment"
        ) {
          throw new Error("Business payment verification failed.");
        }

        if (latest.pushNotificationStatus === "sent") {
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
            "A business payment notification is already in progress.",
          );
        }

        firestoreTransaction.update(paymentRef, {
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
        alreadySent: true,
        message: "Business payment notification was already sent.",
      });
    }

    claimed = true;

    // 5. Send one push request to the Boss and the processing staff.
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
            external_id: recipientIds,
          },
          target_channel: "push",
          headings: {
            en: notificationTitle,
          },
          contents: {
            en: notificationMessage,
          },
          data: {
            type: "business_payment_received",
            transactionId: paymentId,
            businessId,
          },
        }),
      },
    );

    const data = await response.json();

    if (!response.ok) {
      await paymentRef.update({
        pushNotificationStatus: "failed",
      });

      claimed = false;

      console.error("OneSignal business payment error:", data);

      return res.status(502).json({
        success: false,
        message: "OneSignal could not send the business notification.",
      });
    }

    // 6. Record that OneSignal accepted the notification request.
    await paymentRef.update({
      pushNotificationStatus: "sent",
      pushNotificationSentAt:
        require("firebase-admin/firestore").FieldValue
          .serverTimestamp(),
    });

    claimed = false;

    console.log(
      `Business payment notification requested for ${paymentId}. ` +
      `Recipients: ${recipientIds.join(", ")}`,
    );

    return res.status(200).json({
      success: true,
      message: "Business payment notification requested.",
      recipientCount: recipientIds.length,
      data,
    });
  } catch (error) {
    console.error(
      "Business payment notification error:",
      error.message,
    );

    if (claimed && paymentRef) {
      try {
        await paymentRef.update({
          pushNotificationStatus: "failed",
        });
      } catch (updateError) {
        console.error(
          "Unable to release business notification claim:",
          updateError.message,
        );
      }
    }

    if (
      error.message ===
      "A business payment notification is already in progress."
    ) {
      return res.status(409).json({
        success: false,
        message: error.message,
      });
    }

    return res.status(500).json({
      success: false,
      message: "Unable to send business payment notification.",
    });
  }
});

// ============================================================
// BUSINESS WALLET TRANSFER RECEIVED NOTIFICATION
// Sends a push notification ONLY to the Personal Wallet recipient.
// ============================================================

app.post("/send-business-wallet-transfer-notification", async (req, res) => {
  let transferRef;
  let claimed = false;

  try {
    // 1. Authenticate the Boss.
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

    const bossUid = decodedToken.uid;

    const transferId = String(
      req.body?.transferId || "",
    ).trim();

    if (
      !transferId ||
      transferId.includes("/") ||
      transferId.length > 200
    ) {
      return res.status(400).json({
        success: false,
        message: "Valid transfer ID is required.",
      });
    }

    // 2. Read the completed Business Wallet transfer.
    transferRef = db
      .collection("businessWalletTransactions")
      .doc(transferId);

    const transferDoc = await transferRef.get();

    if (!transferDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Business Wallet transfer not found.",
      });
    }

    const transfer = transferDoc.data() || {};

    // 3. Verify that the authenticated user owns this transfer.
    const businessId = String(
      transfer.businessId || "",
    ).trim();

    const ownerId = String(
      transfer.ownerId || "",
    ).trim();

    const recipientUid = String(
      transfer.recipientUid || "",
    ).trim();

    const amount = Number(transfer.amount);

    if (
      businessId !== bossUid ||
      ownerId !== bossUid
    ) {
      return res.status(403).json({
        success: false,
        message: "You cannot notify another Boss's transfer.",
      });
    }

    if (
      !recipientUid ||
      recipientUid.includes("/") ||
      !Number.isFinite(amount) ||
      amount <= 0 ||
      String(transfer.status || "").toLowerCase() !== "completed" ||
      transfer.type !== "business_wallet_transfer_out" ||
      String(transfer.paymentMethod || "").toLowerCase() !==
        "business wallet transfer"
    ) {
      return res.status(400).json({
        success: false,
        message: "Invalid or incomplete Business Wallet transfer.",
      });
    }

    // 4. Verify the business owner.
    const businessDoc = await db
      .collection("businesses")
      .doc(businessId)
      .get();

    if (
      !businessDoc.exists ||
      businessDoc.data()?.ownerId !== bossUid
    ) {
      return res.status(403).json({
        success: false,
        message: "Business owner could not be verified.",
      });
    }

    const businessName = String(
      transfer.businessName || "A business",
    ).trim();

    const notificationTitle = "Business Wallet Transfer Received";

    const notificationMessage =
      `You received $${amount.toFixed(2)} from ` +
      `${businessName} in your Personal Wallet.`;

    // 5. Claim this transfer to prevent duplicate notifications.
    const staleBefore = Date.now() - 2 * 60 * 1000;

    const alreadySent = await db.runTransaction(
      async (firestoreTransaction) => {
        const latestDoc = await firestoreTransaction.get(
          transferRef,
        );

        if (!latestDoc.exists) {
          throw new Error("Business Wallet transfer no longer exists.");
        }

        const latest = latestDoc.data() || {};

        if (
          latest.businessId !== bossUid ||
          latest.ownerId !== bossUid ||
          latest.recipientUid !== recipientUid ||
          String(latest.status || "").toLowerCase() !== "completed" ||
          latest.type !== "business_wallet_transfer_out"
        ) {
          throw new Error("Business Wallet transfer verification failed.");
        }

        if (latest.recipientPushNotificationStatus === "sent") {
          return true;
        }

        const claimedAt =
          latest.recipientPushNotificationClaimedAt;

        const claimedMillis =
          claimedAt && typeof claimedAt.toMillis === "function"
            ? claimedAt.toMillis()
            : 0;

        if (
          latest.recipientPushNotificationStatus === "sending" &&
          claimedMillis > staleBefore
        ) {
          throw new Error(
            "A transfer notification is already in progress.",
          );
        }

        firestoreTransaction.update(transferRef, {
          recipientPushNotificationStatus: "sending",
          recipientPushNotificationClaimedAt:
            require("firebase-admin/firestore").FieldValue
              .serverTimestamp(),
        });

        return false;
      },
    );

    if (alreadySent) {
      return res.status(200).json({
        success: true,
        alreadySent: true,
        message: "Transfer notification was already sent.",
      });
    }

    claimed = true;

    // 6. Send ONLY to the Personal Wallet recipient.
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
            external_id: [recipientUid],
          },
          target_channel: "push",
          headings: {
            en: notificationTitle,
          },
          contents: {
            en: notificationMessage,
          },
          data: {
            type: "business_wallet_transfer_received",
            transactionId: transferId,
            businessId,
          },
        }),
      },
    );

    const data = await response.json();

    if (!response.ok) {
      await transferRef.update({
        recipientPushNotificationStatus: "failed",
      });

      claimed = false;

      console.error(
        "OneSignal business wallet transfer error:",
        data,
      );

      return res.status(502).json({
        success: false,
        message: "OneSignal could not send the transfer notification.",
      });
    }

    // 7. Record successful notification request.
    await transferRef.update({
      recipientPushNotificationStatus: "sent",
      recipientPushNotificationSentAt:
        require("firebase-admin/firestore").FieldValue
          .serverTimestamp(),
    });

    claimed = false;

    console.log(
      `Business Wallet transfer notification requested for ${transferId}. ` +
      `Recipient: ${recipientUid}`,
    );

    return res.status(200).json({
      success: true,
      message: "Transfer notification requested.",
      recipientCount: 1,
      data,
    });
  } catch (error) {
    console.error(
      "Business Wallet transfer notification error:",
      error.message,
    );

    if (claimed && transferRef) {
      try {
        await transferRef.update({
          recipientPushNotificationStatus: "failed",
        });
      } catch (updateError) {
        console.error(
          "Unable to release transfer notification claim:",
          updateError.message,
        );
      }
    }

    if (
      error.message ===
      "A transfer notification is already in progress."
    ) {
      return res.status(409).json({
        success: false,
        message: error.message,
      });
    }

    return res.status(500).json({
      success: false,
      message: "Unable to send transfer notification.",
    });
  }
});


app.listen(PORT, "0.0.0.0", () => {
  console.log(`OneSignal backend running on port ${PORT}`);
});