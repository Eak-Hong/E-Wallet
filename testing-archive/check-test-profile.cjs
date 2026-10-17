const admin = require("firebase-admin");

admin.initializeApp({
  projectId: "demo-ewallet-test",
});

async function main() {
  const user = await admin
    .auth()
    .getUserByEmail("admin-test@example.com");

  const doc = await admin
    .firestore()
    .collection("users")
    .doc(user.uid)
    .get();

  console.log("Project: demo-ewallet-test");
  console.log("Email:", user.email);
  console.log("Auth UID:", user.uid);
  console.log("Profile exists:", doc.exists);
  console.log("Profile data:", doc.data() || null);
}

main().catch((error) => {
  console.error("ERROR:", error.message);
  process.exitCode = 1;
});