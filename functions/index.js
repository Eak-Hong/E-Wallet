require("dotenv").config();

const {setGlobalOptions} = require("firebase-functions");
const {onRequest} = require("firebase-functions/https");
const {onDocumentCreated} = require("firebase-functions/firestore");
const admin = require("firebase-admin");

admin.initializeApp();

const {BakongKHQR, MerchantInfo, khqrData} = require("bakong-khqr");

setGlobalOptions({
  maxInstances: 10,
});

// ============================================================
// GENERATE ADD MONEY KHQR
// ============================================================

exports.createAddMoneyKHQR = onRequest(
    async (req, res) => {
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
        } = req.body;

        // --------------------------------------------------------
        // Validate amount
        // --------------------------------------------------------

        if (!amount || Number(amount) <= 0) {
          return res.status(400).json({
            success: false,
            message: "A valid amount is required.",
          });
        }

        // --------------------------------------------------------
        // Validate required user information
        // --------------------------------------------------------

        if (!firstname || !lastname) {
          return res.status(400).json({
            success: false,
            message: "Firstname and lastname are required.",
          });
        }

        // --------------------------------------------------------
        // Create unique transaction ID
        // --------------------------------------------------------

        const transactionId =
          `EW${Date.now()}${Math.floor(Math.random() * 1000)}`;

        // --------------------------------------------------------
        // Create KHQR merchant information
        // --------------------------------------------------------

        // Temporary SIT/test merchant information.
        // Do not use for real-money transactions.
        // Replace with actual Bakong merchant information
        // after KYC approval and verification.

        const merchantInfo = new MerchantInfo(
            "devit@abaa",
            "E-Wallet",
            "Phnom Penh",
            123456789,
            "DEVBKKHPXXX",
            {
              currency: khqrData.currency.usd,
              amount: Number(amount),
              billNumber: transactionId,
              storeLabel: "E-Wallet",
              terminalLabel: "E-Wallet",
              expirationTimestamp:
                Date.now() + 15 * 60 * 1000,
            },
        );

        // --------------------------------------------------------
        // Generate KHQR
        // --------------------------------------------------------

        const khqr = new BakongKHQR();

        const result =
          khqr.generateMerchant(merchantInfo);

        // --------------------------------------------------------
        // Check generation result
        // --------------------------------------------------------

        if (!result || result.status.code !== 0) {
          return res.status(500).json({
            success: false,
            message: "Failed to generate KHQR.",
            error:
              result && result.status ?
                result.status :
                null,
          });
        }

        // --------------------------------------------------------
        // Return KHQR information
        // --------------------------------------------------------

        return res.status(200).json({
          success: true,
          transactionId: transactionId,
          amount: Number(amount),
          currency: "USD",
          qr: result.data.qr,
          md5: result.data.md5,
          customer: {
            firstname,
            lastname,
            email: email || "",
            phone: phone || "",
          },
        });
      } catch (error) {
        console.error(
            "Create KHQR error:",
            error,
        );

        return res.status(500).json({
          success: false,
          message: "Unable to generate KHQR.",
        });
      }
    },
);

// ============================================================
// SEND TRANSACTION NOTIFICATION
// ============================================================

exports.sendTransactionNotification = onDocumentCreated(
    "transactions/{transactionId}",
    async (event) => {
      try {
        const snapshot = event.data;

        if (!snapshot) {
          console.log(
              "No transaction data found.",
          );
          return;
        }

        const transaction = snapshot.data();

        // --------------------------------------------------------
        // ONLY PROCESS RECEIVED E-WALLET TRANSFERS
        // --------------------------------------------------------

        if (transaction.type !== "Income") {
          console.log(
              "Not a received transfer. Skipping notification.",
          );
          return;
        }

        if (transaction.method !== "E-Wallet Transfer") {
          console.log(
              "Not an E-Wallet transfer. Skipping notification.",
          );
          return;
        }

        // --------------------------------------------------------
        // RECEIVER AND SENDER
        // --------------------------------------------------------

        const receiverId = transaction.userId;
        const senderId = transaction.relatedUserId;

        if (!receiverId) {
          console.log(
              "No receiver userId found.",
          );
          return;
        }

        if (!senderId) {
          console.log(
              "No sender relatedUserId found.",
          );
          return;
        }

        // --------------------------------------------------------
        // GET SENDER INFORMATION
        // --------------------------------------------------------

        const senderDoc = await admin
            .firestore()
            .collection("users")
            .doc(senderId)
            .get();

        const senderData =
          senderDoc.exists ?
            senderDoc.data() :
            {};

        const senderName =
          senderData && senderData.fullName ?
            senderData.fullName :
            "Someone";

        // --------------------------------------------------------
        // AMOUNT
        // --------------------------------------------------------

        const amount =
          transaction.amount !== null &&
          transaction.amount !== undefined ?
            Number(transaction.amount) :
            0;

        // --------------------------------------------------------
        // NOTIFICATION INFORMATION
        // --------------------------------------------------------

        const notificationTitle =
          "Money Received";

        const notificationMessage =
          `${senderName} sent you ` +
          `$${amount.toFixed(2)}.`;

        const transactionId =
          event.params.transactionId;

        // --------------------------------------------------------
        // CREATE IN-APP NOTIFICATION
        // --------------------------------------------------------
        //
        // This creates the notification that appears inside
        // the E-Wallet notification center.
        //
        // Admin SDK bypasses normal Firestore security rules.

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
              date: admin.firestore.FieldValue
                  .serverTimestamp(),
              isRead: false,
            });

        console.log(
            `In-app notification created: ` +
            `${notificationRef.id}`,
        );

        // --------------------------------------------------------
        // GET RECEIVER FCM TOKENS
        // --------------------------------------------------------

        const tokensSnapshot = await admin
            .firestore()
            .collection("users")
            .doc(receiverId)
            .collection("fcmTokens")
            .get();

        if (tokensSnapshot.empty) {
          console.log(
              `No FCM tokens for receiver: ${receiverId}`,
          );

          // The Firestore notification was already
          // successfully created, so we don't return
          // an error.
          return;
        }

        // --------------------------------------------------------
        // KEEP TOKEN + DOCUMENT REFERENCE TOGETHER
        // --------------------------------------------------------
        //
        // This prevents deleting the wrong token document
        // when some documents do not contain a valid token.

        const tokenEntries = tokensSnapshot.docs
            .map((doc) => ({
              ref: doc.ref,
              token: doc.data().token,
            }))
            .filter((entry) => entry.token);

        if (tokenEntries.length === 0) {
          console.log(
              "No valid FCM tokens found.",
          );
          return;
        }

        const tokens = tokenEntries.map(
            (entry) => entry.token,
        );

        // --------------------------------------------------------
        // FCM MESSAGE
        // --------------------------------------------------------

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

        // --------------------------------------------------------
        // SEND FCM
        // --------------------------------------------------------

        const response =
          await admin
              .messaging()
              .sendEachForMulticast(message);

        console.log(
            `FCM sent: ` +
            `${response.successCount} successful, ` +
            `${response.failureCount} failed.`,
        );

        // --------------------------------------------------------
        // REMOVE INVALID TOKENS
        // --------------------------------------------------------

        const cleanupPromises = [];

        response.responses.forEach(
            (result, index) => {
              if (!result.success) {
                const errorCode =
                  result.error &&
                  result.error.code ?
                    result.error.code :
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

                  console.log(
                      `Removed invalid FCM token ` +
                      `for receiver: ${receiverId}`,
                  );
                }
              }
            },
        );

        await Promise.all(
            cleanupPromises,
        );

        console.log(
            "FCM notification processing completed.",
        );
      } catch (error) {
        console.error(
            "FCM notification error:",
            error,
        );
      }
    },
);
