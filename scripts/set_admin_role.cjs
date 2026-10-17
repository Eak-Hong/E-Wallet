
const admin = require("../functions/node_modules/firebase-admin");
const readline = require("readline");

const rl = readline.createInterface({
  input: process.stdin,
  output: process.stdout,
});

async function main() {
  try {
    admin.initializeApp({
      credential: admin.credential.applicationDefault(),
      projectId: "e-wallet-83260",
    });

    const email = await new Promise((resolve) => {
      rl.question("Enter the NEW admin account email: ", resolve);
    });

    const normalizedEmail = email.trim().toLowerCase();

    if (!normalizedEmail) {
      throw new Error("Email cannot be empty.");
    }

    const auth = admin.auth();
    const user = await auth.getUserByEmail(normalizedEmail);

    console.log(`Found account: ${user.email}`);
    console.log(`Email verified: ${user.emailVerified}`);

    const confirmation = await new Promise((resolve) => {
      rl.question(
        'Type "MAKE ADMIN" to grant this account admin access: ',
        resolve,
      );
    });

    if (confirmation.trim() !== "MAKE ADMIN") {
      console.log("Cancelled. No changes were made.");
      return;
    }

    const existingClaims = user.customClaims || {};

    await auth.setCustomUserClaims(user.uid, {
      ...existingClaims,
      admin: true,
    });

    const updatedUser = await auth.getUser(user.uid);

    console.log("Admin claim assigned successfully.");
    console.log(`Account: ${updatedUser.email}`);
    console.log(`Admin claim: ${updatedUser.customClaims?.admin === true}`);
    console.log("Sign out and sign back in to refresh the user's token.");
  } catch (error) {
    console.error("Admin role setup failed:", error.message);
    process.exitCode = 1;
  } finally {
    rl.close();
    await admin.app().delete().catch(() => {});
  }
}

main();
