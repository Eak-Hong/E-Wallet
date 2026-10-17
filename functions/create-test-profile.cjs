const admin = require("firebase-admin");

const expectedProject = "demo-ewallet-test";

if (
  process.env.FIREBASE_AUTH_EMULATOR_HOST !== "127.0.0.1:9099" ||
  process.env.FIRESTORE_EMULATOR_HOST !== "127.0.0.1:8080" ||
  process.env.GCLOUD_PROJECT !== expectedProject
) {
  throw new Error(
    "Stopped: configure the local Auth and Firestore emulators first."
  );
}

admin.initializeApp({ projectId: expectedProject });

async function main() {
  const user = await admin.auth().getUserByEmail(
    "admin-test@example.com"
  );

  const profileRef = admin.firestore()
    .collection("users")
    .doc(user.uid);

  await profileRef.set({
    fullName: "Test Admin",
    name: "Test Admin",
    email: user.email,
    phone: "",
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  }, { merge: true });

  const profile = await profileRef.get();

  console.log("Project:", expectedProject);
  console.log("Profile created:", profile.exists);
  console.log("Email:", user.email);
  console.log("UID:", user.uid);
}

main().catch((error) => {
  console.error("ERROR:", error.message);
  process.exitCode = 1;
});
