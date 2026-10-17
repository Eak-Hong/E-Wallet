const admin = require("./functions/node_modules/firebase-admin");

admin.initializeApp({ projectId: "demo-ewallet-test" });

async function main() {
  const db = admin.firestore();
  const userId = "fraud-repeat-test-user";
  const recipientId = "fraud-test-recipient";
  const now = Date.now();

  // Create three completed transfers to the same recipient.
  for (let i = 0; i < 3; i++) {
    const ref = db.collection("transactions").doc();

    await ref.set({
      userId,
      relatedUserId: recipientId,
      amount: 50,
      currency: "USD",
      type: "Expense",
      method: "E-Wallet Transfer",
      title: `Sent to test recipient ${i + 1}`,
      status: "completed",
      date: admin.firestore.Timestamp.fromMillis(
        now - (2 - i) * 60000
      )
    });

    console.log(`Created transfer ${i + 1}: ${ref.id}`);

    // Allow the trigger to process each transfer before continuing.
    await new Promise(resolve => setTimeout(resolve, 1500));
  }

  // The latest transfer should have an alert.
  const query = await db.collection("transactions")
    .where("userId", "==", userId)
    .get();

  let found = false;

  for (const transaction of query.docs) {
    const alert = await db.collection("fraudAlerts")
      .doc(transaction.id)
      .get();

    if (alert.exists) {
      const data = alert.data();

      if (data.reasons.some(reason =>
        reason.includes("same recipient")
      )) {
        console.log("\nSUCCESS: Repeated-transfer rule triggered!");
        console.log(JSON.stringify(data, null, 2));
        found = true;
      }
    }
  }

  if (!found) {
    console.log(
      "\nNo repeated-transfer alert found. Check the Functions Emulator logs."
    );
    process.exitCode = 1;
  }

  await admin.app().delete();
}

main().catch(async error => {
  console.error(error);
  await admin.app().delete();
  process.exitCode = 1;
});
