const admin = require("./functions/node_modules/firebase-admin");

admin.initializeApp({ projectId: "demo-ewallet-test" });

async function main() {
  const db = admin.firestore();
  const userId = "fraud-test-high-user";
  const now = Date.now();

  // Create four earlier completed transactions.
  for (let i = 0; i < 4; i++) {
    await db.collection("transactions").add({
      userId,
      amount: 20,
      currency: "USD",
      type: "Expense",
      method: "E-Wallet Transfer",
      title: `Test transfer ${i + 1}`,
      status: "completed",
      date: admin.firestore.Timestamp.fromMillis(now - (i + 1) * 60000)
    });
  }

  // Create the fifth transaction with a large amount.
  const ref = db.collection("transactions").doc();

  await ref.set({
    userId,
    amount: 6000,
    currency: "USD",
    type: "Expense",
    method: "E-Wallet Transfer",
    title: "Sent to High Risk Test Recipient",
    status: "completed",
    date: admin.firestore.Timestamp.fromMillis(now)
  });

  console.log("High-risk test transaction:", ref.id);

  const alertRef = db.collection("fraudAlerts").doc(ref.id);

  for (let i = 0; i < 20; i++) {
    await new Promise(resolve => setTimeout(resolve, 1000));
    const snap = await alertRef.get();

    if (snap.exists) {
      console.log("Fraud alert:");
      console.log(JSON.stringify(snap.data(), null, 2));
      await admin.app().delete();
      return;
    }
  }

  console.log("No alert found. Check the Functions Emulator logs.");
  await admin.app().delete();
  process.exitCode = 1;
}

main().catch(async error => {
  console.error(error);
  await admin.app().delete();
  process.exitCode = 1;
});
