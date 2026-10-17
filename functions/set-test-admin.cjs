const admin = require("firebase-admin");

const projectId = "demo-ewallet-test";
const email = "admin-test@example.com";

if (process.env.FIREBASE_AUTH_EMULATOR_HOST !== "127.0.0.1:9099") {
  console.error("Stopped: Auth Emulator is not explicitly configured.");
  process.exit(1);
}

if (process.env.GCLOUD_PROJECT !== projectId) {
  console.error("Stopped: GCLOUD_PROJECT must be demo-ewallet-test.");
  process.exit(1);
}

admin.initializeApp({ projectId });

async function main() {
  const user = await admin.auth().getUserByEmail(email);

  await admin.auth().setCustomUserClaims(user.uid, {
    ...(user.customClaims || {}),
    admin: true,
  });

  console.log("Local admin claim assigned successfully.");
  console.log("Project:", projectId);
  console.log("Email:", user.email);
  console.log("UID:", user.uid);
}

main().catch((error) => {
  console.error("Failed:", error.message);
  process.exitCode = 1;
});
