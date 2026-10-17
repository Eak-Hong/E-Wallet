
const admin = require("./functions/node_modules/firebase-admin");

admin.initializeApp({
  projectId: "demo-ewallet-test",
});

async function main() {
  const user = await admin.auth().getUserByEmail(
    "admin-test@example.com",
  );

  const claims = user.customClaims || {};
  claims.admin = true;

  await admin.auth().setCustomUserClaims(user.uid, claims);

  console.log("Admin claim assigned in the emulator.");
  console.log("Test UID:", user.uid);
}

main()
    .catch((error) => {
      console.error("Failed to assign admin claim:", error.message);
      process.exitCode = 1;
    })
    .finally(() => admin.app().delete());
