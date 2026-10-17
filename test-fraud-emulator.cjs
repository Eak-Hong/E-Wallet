const admin = require("./functions/node_modules/firebase-admin");

const projectId = "demo-ewallet-test";
const dbHost = "127.0.0.1:8080";

if (!process.env.FIRESTORE_EMULATOR_HOST) {
  console.error("Firestore emulator is not configured. Test stopped.");
  process.exit(1);
}

admin.initializeApp({ projectId });

async function main() {
  const db = admin.firestore();
  const transactionRef = db.collection("transactions").doc();

  await transactionRef.set({
    userId: "fraud-test-user-001",
    amount: 1200,
    currency: "USD",
    type: "Expense",
    method: "E-Wallet Transfer",
    title: "Sent to Demo Recipient",
    status: "completed",
    date: admin.firestore.FieldValue.serverTimestamp()
  });

  console.log("Test transaction created:", transactionRef.id);
  console.log("Waiting for fraud detection...");

  const alertRef = db.collection("fraudAlerts").doc(transactionRef.id);

  for (let attempt = 0; attempt < 20; attempt++) {
    await new Promise(resolve => setTimeout(resolve, 1000));
    const alert = await alertRef.get();

    if (alert.exists) {
      console.log("SUCCESS: Fraud alert detected!");
      console.log(JSON.stringify(alert.data(), null, 2));
      await admin.app().delete();
      return;
    }
  }

  console.log("No alert appeared within 20 seconds.");
  console.log("Check the emulator Functions logs for errors.");
  await admin.app().delete();
  process.exitCode = 1;
}

main().catch(async error => {
  console.error(error);
  await admin.app().delete();
  process.exitCode = 1;
});
