const admin = require("./functions/node_modules/firebase-admin");

admin.initializeApp({ projectId: "demo-ewallet-test" });

async function main() {
  const db = admin.firestore();
  const alertId = "TEST-FRAUD-001";

  await db.collection("fraudAlerts").doc(alertId).set({
    transactionId: alertId,
    userId: "demo-test-user",
    amount: 9500,
    currency: "USD",
    transactionType: "transfer",
    method: "wallet",
    recipientId: "demo-test-recipient",
    riskScore: 95,
    riskLevel: "high",
    reasons: ["Test alert created for admin review testing"],
    reviewStatus: "pending",
    detectionVersion: "test",
    createdAt: admin.firestore.FieldValue.serverTimestamp()
  });

  console.log("Created demo fraud alert:", alertId);
}

main()
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  })
  .finally(() => admin.app().delete());
