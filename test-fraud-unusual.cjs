const admin = require("./functions/node_modules/firebase-admin");

admin.initializeApp({ projectId: "demo-ewallet-test" });

async function main() {
  const db = admin.firestore();
  const userId = "fraud-unusual-test-user";
  const now = Date.now();

  // Create five completed historical transactions of $600 each.
  for (let i = 0; i < 5; i++) {
    await db.collection("transactions").add({
      userId,
      amount: 600,
      currency: "USD",
      type: "Expense",
      method: "E-Wallet Transfer",
      title: `Historical test transaction ${i + 1}`,
      status: "completed",
      date: admin.firestore.Timestamp.fromMillis(
        now - (i + 1) * 60000
      )
    });
  }

  console.log("Created five historical transactions of $600 each.");
  console.log("Historical average: $600.00");
  console.log("Expected unusual-amount threshold: $1,800.00");

  // Create the $2,000 test transaction.
  const ref = db.collection("transactions").doc();

  await ref.set({
    userId,
    amount: 2000,
    currency: "USD",
    type: "Expense",
    method: "E-Wallet Transfer",
    title: "Unusual Amount Test",
    status: "completed",
    date: admin.firestore.Timestamp.fromMillis(now)
  });

  console.log("Test transaction created:", ref.id);
  console.log("Waiting for fraud detection...");

  const alertRef = db.collection("fraudAlerts").doc(ref.id);

  for (let i = 0; i < 20; i++) {
    await new Promise(resolve => setTimeout(resolve, 1000));
    const snap = await alertRef.get();

    if (snap.exists) {
      const data = snap.data();

      console.log("\nFraud alert:");
      console.log(JSON.stringify(data, null, 2));

      const unusualRuleTriggered = data.reasons.some(reason =>
        reason.includes("unusually large compared with recent history")
      );

      if (unusualRuleTriggered) {
        console.log("\nSUCCESS: Unusual-amount rule triggered!");
      } else {
        console.log("\nALERT CREATED, BUT UNUSUAL-AMOUNT RULE DID NOT TRIGGER.");
        process.exitCode = 1;
      }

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
