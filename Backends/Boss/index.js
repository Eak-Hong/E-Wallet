require("dotenv").config();

const express = require("express");
const crypto = require("crypto");
function getCambodiaDayRange(now = new Date()) {
  const parts = new Intl.DateTimeFormat("en-US", {
    timeZone: "Asia/Phnom_Penh",
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).formatToParts(now);

  const values = {};

  for (const part of parts) {
    if (part.type !== "literal") {
      values[part.type] = part.value;
    }
  }

  const year = Number(values.year);
  const month = Number(values.month);
  const day = Number(values.day);

  const dayKey = `${values.year}-${values.month}-${values.day}`;

  // Cambodia uses UTC+7.
  const startUtc = Date.UTC(year, month - 1, day) - 7 * 60 * 60 * 1000;

  return {
    dayKey,
    start: new Date(startUtc),
    end: new Date(startUtc + 24 * 60 * 60 * 1000),
  };
}
const { initializeApp, cert } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const {
  getFirestore,
  FieldValue,
  Timestamp,
} = require("firebase-admin/firestore");

const app = express();
const PORT = process.env.PORT || 3000;

app.use((req, res, next) => {
  res.set("Access-Control-Allow-Origin", "*");
  res.set("Access-Control-Allow-Headers", "Authorization, Content-Type");
  res.set("Access-Control-Allow-Methods", "GET, POST, OPTIONS");

  if (req.method === "OPTIONS") {
    return res.status(204).send("");
  }

  next();
});

app.use(express.json({ limit: "1mb" }));

// Initialize Firebase Admin using a private environment variable.
// Do not put service-account credentials in this source file.
let firebaseReady = false;

try {
  const serviceAccountJson = process.env.FIREBASE_SERVICE_ACCOUNT_JSON;

  if (serviceAccountJson) {
    const serviceAccount = JSON.parse(serviceAccountJson);

    initializeApp({
      credential: cert(serviceAccount),
    });

    firebaseReady = true;
    console.log("Firebase Admin initialized.");
  } else {
    console.warn("FIREBASE_SERVICE_ACCOUNT_JSON is not configured.");
  }
} catch (error) {
  console.error("Firebase Admin initialization failed:", error.message);
}

function getDb() {
  if (!firebaseReady) {
    const error = new Error("Firebase service is not configured.");
    error.statusCode = 503;
    throw error;
  }

  return getFirestore();
}

function isAuthError(error) {
  return (
    [
      "auth/argument-error",
      "auth/id-token-expired",
      "auth/invalid-id-token",
      "auth/user-disabled",
    ].includes(error.code) ||
    error.message === "UNAUTHENTICATED" ||
    error.message === "INVALID_ACCOUNT"
  );
}

async function authenticate(req, res, next) {
  try {
    if (!firebaseReady) {
      return res.status(503).json({
        success: false,
        message: "Firebase service is not configured.",
      });
    }

    const authorization = req.get("Authorization") || "";
    const match = authorization.match(/^Bearer (.+)$/);

    if (!match) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    const decoded = await getAuth().verifyIdToken(match[1]);
    const user = await getAuth().getUser(decoded.uid);

    if (!user.email || user.disabled) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    req.authUser = {
      uid: user.uid,
      email: user.email,
      isAdmin: decoded.admin === true,
    };

    next();
  } catch (error) {
    console.error("Authentication failed:", error.message);

    if (isAuthError(error)) {
      return res.status(401).json({
        success: false,
        message: "Authentication required.",
      });
    }

    return res.status(500).json({
      success: false,
      message: "Unable to authenticate your account.",
    });
  }
}

function requireAdmin(req, res, next) {
  if (req.authUser?.isAdmin !== true) {
    return res.status(403).json({
      success: false,
      message: "Admin access required.",
    });
  }

  next();
}

app.get("/health", (req, res) => {
  res.status(200).json({
    success: true,
    service: "E-Wallet Boss Access API",
    firebaseReady,
  });
});

// Submit a Boss Access request.
app.post("/requestBossAccess", authenticate, async (req, res) => {
  try {
    const user = req.authUser;
    const db = getDb();

    const requestRef = db.collection("bossRequests").doc(user.uid);
    const approvalRef = db.collection("bossApprovals").doc(user.uid);
    const businessRef = db.collection("businesses").doc(user.uid);

    const result = await db.runTransaction(async (tx) => {
      const requestDoc = await tx.get(requestRef);
      const approvalDoc = await tx.get(approvalRef);
      const businessDoc = await tx.get(businessRef);

      if (approvalDoc.exists || businessDoc.exists) {
        return "ALREADY_APPROVED";
      }

      if (requestDoc.exists && requestDoc.data().status === "pending") {
        return "ALREADY_PENDING";
      }

      tx.set(requestRef, {
        userId: user.uid,
        email: user.email,
        status: "pending",
        requestedAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
        reviewedAt: null,
        reviewedBy: null,
        reviewNotes: "",
      });

      return "SUBMITTED";
    });

    if (result === "ALREADY_APPROVED") {
      return res.status(409).json({
        success: false,
        message: "This account already has Boss access.",
      });
    }

    if (result === "ALREADY_PENDING") {
      return res.status(409).json({
        success: false,
        message: "Your Boss access request is already pending.",
      });
    }

    return res.status(201).json({
      success: true,
      message: "Boss access request submitted successfully.",
    });
  } catch (error) {
    console.error("requestBossAccess failed:", error);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: "Unable to submit Boss access request.",
    });
  }
});

// Review a Boss Access request. Admin custom claim required.
app.post("/reviewBossRequest", authenticate, requireAdmin, async (req, res) => {
  try {
    const reviewer = req.authUser;
    const requestId =
      typeof req.body.requestId === "string" ? req.body.requestId.trim() : "";
    const decision = req.body.decision;
    const reviewNotes =
      typeof req.body.reviewNotes === "string" ? req.body.reviewNotes : "";

    if (!requestId || requestId.length > 200 || requestId.includes("/")) {
      return res.status(400).json({
        success: false,
        message: "Invalid request ID.",
      });
    }

    if (decision !== "approved" && decision !== "rejected") {
      return res.status(400).json({
        success: false,
        message: "Decision must be approved or rejected.",
      });
    }

    if (reviewNotes.length > 2000) {
      return res.status(400).json({
        success: false,
        message: "Review notes must be at most 2,000 characters.",
      });
    }

    const db = getDb();
    const requestRef = db.collection("bossRequests").doc(requestId);
    const approvalRef = db.collection("bossApprovals").doc(requestId);
    const businessRef = db.collection("businesses").doc(requestId);

    const result = await db.runTransaction(async (tx) => {
      const requestDoc = await tx.get(requestRef);
      const approvalDoc = await tx.get(approvalRef);
      const businessDoc = await tx.get(businessRef);

      if (!requestDoc.exists) return "NOT_FOUND";
      if (requestDoc.data().status !== "pending") return "NOT_PENDING";

      if (decision === "approved" && businessDoc.exists) {
        return "BUSINESS_EXISTS";
      }

      tx.update(requestRef, {
        status: decision,
        reviewedBy: {
          uid: reviewer.uid,
          email: reviewer.email,
        },
        reviewedAt: FieldValue.serverTimestamp(),
        reviewNotes: reviewNotes.trim(),
        updatedAt: FieldValue.serverTimestamp(),
      });

      if (decision === "approved") {
        tx.set(approvalRef, {
          userId: requestId,
          status: "approved",
          approvedBy: {
            uid: reviewer.uid,
            email: reviewer.email,
          },
          approvedAt: FieldValue.serverTimestamp(),
        });
      } else if (approvalDoc.exists) {
        tx.delete(approvalRef);
      }

      return "SAVED";
    });

    if (result === "NOT_FOUND") {
      return res.status(404).json({
        success: false,
        message: "Boss access request not found.",
      });
    }

    if (result === "NOT_PENDING") {
      return res.status(409).json({
        success: false,
        message: "This request has already been reviewed.",
      });
    }

    if (result === "BUSINESS_EXISTS") {
      return res.status(409).json({
        success: false,
        message: "This account already has a business.",
      });
    }

    return res.status(200).json({
      success: true,
      message: "Boss access request reviewed successfully.",
      requestId,
      status: decision,
    });
  } catch (error) {
    console.error("reviewBossRequest failed:", error);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: "Unable to review Boss access request.",
    });
  }
});

// Create a business for an approved Boss account.
app.post("/createBusiness", authenticate, async (req, res) => {
  try {
    const user = req.authUser;
    const businessName =
      typeof req.body.businessName === "string"
        ? req.body.businessName.trim()
        : "";

    if (businessName.length < 2 || businessName.length > 100) {
      return res.status(400).json({
        success: false,
        message: "Business name must be 2 to 100 characters.",
      });
    }

    const db = getDb();
    const businessId = user.uid;

    const businessRef = db.collection("businesses").doc(businessId);
    const walletRef = db.collection("businessWallets").doc(businessId);
    const approvalRef = db.collection("bossApprovals").doc(businessId);

    const result = await db.runTransaction(async (tx) => {
      const approvalDoc = await tx.get(approvalRef);
      const businessDoc = await tx.get(businessRef);
      const walletDoc = await tx.get(walletRef);

      if (!approvalDoc.exists || approvalDoc.data().status !== "approved") {
        return "NOT_APPROVED";
      }

      if (businessDoc.exists || walletDoc.exists) {
        return "ALREADY_EXISTS";
      }

      const now = FieldValue.serverTimestamp();

      tx.create(businessRef, {
        businessId,
        businessName,
        ownerId: user.uid,
        ownerEmail: user.email,
        status: "active",
        currency: "USD",
        createdAt: now,
        updatedAt: now,
      });

      tx.create(walletRef, {
        businessId,
        ownerId: user.uid,
        balance: 0,
        currency: "USD",
        createdAt: now,
        updatedAt: now,
      });

      return "CREATED";
    });

    if (result === "NOT_APPROVED") {
      return res.status(403).json({
        success: false,
        message: "Boss access has not been approved.",
      });
    }

    if (result === "ALREADY_EXISTS") {
      return res.status(409).json({
        success: false,
        message: "A business already exists for this account.",
      });
    }

    return res.status(201).json({
      success: true,
      message: "Business created successfully.",
      businessId,
      businessName,
    });
  } catch (error) {
    console.error("createBusiness failed:", error);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: "Unable to create business.",
    });
  }
});

// Add a staff member to the signed-in Boss's business.

app.post("/addStaff", authenticate, async (req, res) => {
  let createdStaffUid = null;

  try {
    const boss = req.authUser;

    const staffName =
      typeof req.body.staffName === "string" ? req.body.staffName.trim() : "";

    const staffEmail =
      typeof req.body.staffEmail === "string"
        ? req.body.staffEmail.trim().toLowerCase()
        : "";

    if (staffName.length < 2 || staffName.length > 80) {
      return res.status(400).json({
        success: false,
        message: "Staff name must be 2 to 80 characters.",
      });
    }

    if (
      staffEmail.length > 254 ||
      !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(staffEmail)
    ) {
      return res.status(400).json({
        success: false,
        message: "Please enter a valid staff email address.",
      });
    }

    if (staffEmail === boss.email.toLowerCase()) {
      return res.status(400).json({
        success: false,
        message: "You cannot add your own account as staff.",
      });
    }

    const db = getDb();
    const businessId = boss.uid;
    const businessRef = db.collection("businesses").doc(businessId);

    // Confirm that this Boss owns an active business.
    const businessDoc = await businessRef.get();

    if (!businessDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Business not found.",
      });
    }

    const business = businessDoc.data();

    if (business.ownerId !== boss.uid || business.status !== "active") {
      return res.status(403).json({
        success: false,
        message: "You do not have permission to add staff.",
      });
    }

    // Create a separate Firebase Authentication account.
    const staffUser = await getAuth().createUser({
      email: staffEmail,
      displayName: staffName,
      emailVerified: false,
      disabled: false,
    });

    createdStaffUid = staffUser.uid;

    // Generate an account number that is not already in use.
    let accountNumber = null;

    for (let attempt = 0; attempt < 10; attempt++) {
      const candidate = Math.floor(10000000 + Math.random() * 90000000);

      const existingAccount = await db
        .collection("users")
        .where("accountNumber", "==", candidate)
        .limit(1)
        .get();

      if (existingAccount.empty) {
        accountNumber = candidate;
        break;
      }
    }

    if (accountNumber === null) {
      throw new Error("Unable to generate a unique account number.");
    }

    // Prepare the staff profile and supporting documents.
    const batch = db.batch();

    const userRef = db.collection("users").doc(staffUser.uid);
    const walletRef = db.collection("wallets").doc(staffUser.uid);
    const settingsRef = db.collection("settings").doc(staffUser.uid);
    const staffRef = businessRef.collection("staff").doc(staffUser.uid);

    // Standard user profile with staff identification.
    batch.set(userRef, {
      fullName: staffName,
      phone: "",
      email: staffEmail,
      accountNumber,
      role: "staff",
      businessId,
      ownerId: boss.uid,
      createdAt: FieldValue.serverTimestamp(),
    });

    // Initialize the staff wallet.
    batch.set(walletRef, {
      balance: 0.0,
      currency: "USD",
      updatedAt: FieldValue.serverTimestamp(),
    });

    // Initialize settings consistently with normal registration.
    batch.set(settingsRef, {
      language: "en",
      darkMode: false,
      notificationsEnabled: true,
      twoFactorEnabled: true,
    });

    // Preserve the existing Boss staff-management record.
    batch.set(staffRef, {
      staffUid: staffUser.uid,
      businessId,
      ownerId: boss.uid,
      name: staffName,
      email: staffEmail,
      role: "staff",
      status: "active",
      createdAt: FieldValue.serverTimestamp(),
      createdBy: boss.uid,
    });

    // Commit all four documents together.
    await batch.commit();

    return res.status(201).json({
      success: true,
      message: "Staff account created successfully.",
      staffUid: staffUser.uid,
      staffName,
      staffEmail,
      businessId,
    });
  } catch (error) {
    // Remove the Auth account if saving the Firestore records failed.
    if (createdStaffUid) {
      try {
        await getAuth().deleteUser(createdStaffUid);
      } catch (cleanupError) {
        console.error(
          "Unable to clean up staff account:",
          cleanupError.message,
        );
      }
    }

    if (error.code === "auth/email-already-exists") {
      return res.status(409).json({
        success: false,
        message: "This email address is already registered.",
      });
    }

    if (error.code === "auth/invalid-email") {
      return res.status(400).json({
        success: false,
        message: "Please enter a valid staff email address.",
      });
    }

    console.error("addStaff failed:", error);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: "Unable to add staff member.",
    });
  }
});

// Retrieve staff members belonging to the signed-in Boss's business.
app.get("/getMyStaff", authenticate, async (req, res) => {
  try {
    const boss = req.authUser;
    const db = getDb();

    const businessRef = db.collection("businesses").doc(boss.uid);
    const businessDoc = await businessRef.get();

    if (!businessDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Business not found.",
      });
    }

    const business = businessDoc.data();

    if (business.ownerId !== boss.uid || business.status !== "active") {
      return res.status(403).json({
        success: false,
        message: "You do not have permission to view staff.",
      });
    }

    const staffSnapshot = await businessRef
      .collection("staff")
      .orderBy("createdAt", "desc")
      .get();

    const staff = staffSnapshot.docs.map((doc) => ({
      staffUid: doc.id,
      ...doc.data(),
    }));

    return res.status(200).json({
      success: true,
      staff,
      count: staff.length,
    });
  } catch (error) {
    console.error("getMyStaff failed:", error);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: "Unable to retrieve staff members.",
    });
  }
});

// Retrieve the signed-in user's Boss approval and business status.
app.post("/getMyBusiness", authenticate, async (req, res) => {
  try {
    const user = req.authUser;
    const db = getDb();

    const [approvalDoc, businessDoc] = await Promise.all([
      db.collection("bossApprovals").doc(user.uid).get(),
      db.collection("businesses").doc(user.uid).get(),
    ]);

    const approved =
      approvalDoc.exists && approvalDoc.data().status === "approved";

    if (!businessDoc.exists) {
      return res.status(200).json({
        success: true,
        approved,
        exists: false,
      });
    }

    const business = businessDoc.data();

    return res.status(200).json({
      success: true,
      approved,
      exists: true,
      businessId: business.businessId,
      businessName: business.businessName,
      status: business.status,
    });
  } catch (error) {
    console.error("getMyBusiness failed:", error);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: "Unable to retrieve business information.",
    });
  }
});

// Retrieve business details for an active staff member.
app.get("/getStaffBusiness", authenticate, async (req, res) => {
  try {
    const user = req.authUser;
    const db = getDb();

    // Verify the signed-in user's staff profile.
    const userRef = db.collection("users").doc(user.uid);
    const userDoc = await userRef.get();

    if (!userDoc.exists) {
      return res.status(403).json({
        success: false,
        message: "Staff profile not found.",
      });
    }

    const profile = userDoc.data();

    if (profile.role !== "staff") {
      return res.status(403).json({
        success: false,
        message: "Staff access only.",
      });
    }

    const businessId = profile.businessId;
    const ownerId = profile.ownerId;

    if (
      typeof businessId !== "string" ||
      !businessId ||
      typeof ownerId !== "string" ||
      !ownerId
    ) {
      return res.status(403).json({
        success: false,
        message: "Staff business information is incomplete.",
      });
    }

    // Verify the staff member's business membership.
    const businessRef = db.collection("businesses").doc(businessId);
    const staffRef = businessRef.collection("staff").doc(user.uid);

    const [staffDoc, businessDoc] = await Promise.all([
      staffRef.get(),
      businessRef.get(),
    ]);

    if (!staffDoc.exists || !businessDoc.exists) {
      return res.status(403).json({
        success: false,
        message: "Staff business access could not be verified.",
      });
    }

    const staff = staffDoc.data();
    const business = businessDoc.data();

    if (
      staff.status !== "active" ||
      staff.role !== "staff" ||
      staff.businessId !== businessId ||
      staff.ownerId !== ownerId ||
      business.ownerId !== ownerId ||
      business.status !== "active"
    ) {
      return res.status(403).json({
        success: false,
        message: "Your staff or business access is inactive.",
      });
    }

    return res.status(200).json({
      success: true,
      business: {
        businessId,
        businessName: business.businessName || "",
        status: business.status,
        currency: business.currency || "USD",
      },
      staff: {
        staffUid: user.uid,
        name: profile.fullName || staff.name || "",
        email: profile.email || staff.email || "",
        role: "staff",
        profilePhoto: profile.profilePhoto || "",
      },
    });
  } catch (error) {
    console.error("getStaffBusiness failed:", error);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: "Unable to retrieve staff business information.",
    });
  }
});

// Update the authenticated Staff member's own profile.
app.post("/updateStaffProfile", authenticate, async (req, res) => {
  try {
    const user = req.authUser;
    const db = getDb();

    const name = typeof req.body.name === "string" ? req.body.name.trim() : "";

    const profilePhoto = req.body.profilePhoto;

    if (name.length < 2 || name.length > 80) {
      return res.status(400).json({
        success: false,
        message: "Staff name must be 2 to 80 characters.",
      });
    }

    if (
      profilePhoto !== undefined &&
      (typeof profilePhoto !== "string" ||
        profilePhoto.length > 700000 ||
        !/^data:image\/(jpeg|png|webp|gif);base64,[A-Za-z0-9+/]+=*$/.test(
          profilePhoto,
        ))
    ) {
      return res.status(400).json({
        success: false,
        message: "Invalid profile photo.",
      });
    }

    const userRef = db.collection("users").doc(user.uid);
    const userDoc = await userRef.get();

    if (!userDoc.exists) {
      return res.status(403).json({
        success: false,
        message: "Staff profile not found.",
      });
    }

    const profile = userDoc.data();

    if (profile.role !== "staff") {
      return res.status(403).json({
        success: false,
        message: "Staff access only.",
      });
    }

    const businessId = profile.businessId;
    const ownerId = profile.ownerId;

    if (
      typeof businessId !== "string" ||
      !businessId ||
      typeof ownerId !== "string" ||
      !ownerId
    ) {
      return res.status(403).json({
        success: false,
        message: "Staff business information is incomplete.",
      });
    }

    const businessRef = db.collection("businesses").doc(businessId);
    const staffRef = businessRef.collection("staff").doc(user.uid);

    const [staffDoc, businessDoc] = await Promise.all([
      staffRef.get(),
      businessRef.get(),
    ]);

    if (!staffDoc.exists || !businessDoc.exists) {
      return res.status(403).json({
        success: false,
        message: "Staff business access could not be verified.",
      });
    }

    const staff = staffDoc.data();
    const business = businessDoc.data();

    if (
      staff.status !== "active" ||
      staff.role !== "staff" ||
      staff.businessId !== businessId ||
      staff.ownerId !== ownerId ||
      business.ownerId !== ownerId ||
      business.status !== "active"
    ) {
      return res.status(403).json({
        success: false,
        message: "Your staff or business access is inactive.",
      });
    }

    const updates = {
      fullName: name,
      updatedAt: FieldValue.serverTimestamp(),
    };

    const staffUpdates = {
      name,
      updatedAt: FieldValue.serverTimestamp(),
    };

    if (profilePhoto !== undefined) {
      updates.profilePhoto = profilePhoto;
    }

    const batch = db.batch();

    batch.update(userRef, updates);
    batch.update(staffRef, staffUpdates);

    await batch.commit();

    return res.status(200).json({
      success: true,
      message: "Staff profile updated successfully.",
      name,
      profilePhoto: profilePhoto ?? profile.profilePhoto ?? null,
    });
  } catch (error) {
    console.error("updateStaffProfile failed:", error);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: "Unable to update staff profile.",
    });
  }
});

// Retrieve the authenticated Boss or Staff member's business wallet.
app.get("/getBusinessWallet", authenticate, async (req, res) => {
  try {
    const user = req.authUser;
    const db = getDb();

    let businessId;
    let ownerId;

    // Check whether the signed-in user is an active Staff member.
    const profileDoc = await db.collection("users").doc(user.uid).get();

    const profile = profileDoc.exists ? profileDoc.data() : {};

    if (profile.role === "staff") {
      businessId = profile.businessId;
      ownerId = profile.ownerId;

      if (
        typeof businessId !== "string" ||
        !businessId ||
        typeof ownerId !== "string" ||
        !ownerId
      ) {
        return res.status(403).json({
          success: false,
          message: "Staff business information is incomplete.",
        });
      }

      const businessRef = db.collection("businesses").doc(businessId);
      const staffRef = businessRef.collection("staff").doc(user.uid);

      const [businessDoc, staffDoc] = await Promise.all([
        businessRef.get(),
        staffRef.get(),
      ]);

      if (!businessDoc.exists || !staffDoc.exists) {
        return res.status(403).json({
          success: false,
          message: "Staff business access could not be verified.",
        });
      }

      const business = businessDoc.data();
      const staff = staffDoc.data();

      if (
        staff.status !== "active" ||
        staff.role !== "staff" ||
        staff.businessId !== businessId ||
        staff.ownerId !== ownerId ||
        business.ownerId !== ownerId ||
        business.status !== "active"
      ) {
        return res.status(403).json({
          success: false,
          message: "Your staff or business access is inactive.",
        });
      }
    } else {
      // Boss can access only the business owned by their own account.
      businessId = user.uid;
      ownerId = user.uid;

      const approvalDoc = await db
        .collection("bossApprovals")
        .doc(user.uid)
        .get();

      if (!approvalDoc.exists || approvalDoc.data().status !== "approved") {
        return res.status(403).json({
          success: false,
          message: "Boss access has not been approved.",
        });
      }
    }

    const businessRef = db.collection("businesses").doc(businessId);
    const walletRef = db.collection("businessWallets").doc(businessId);

    const [businessDoc, walletDoc] = await Promise.all([
      businessRef.get(),
      walletRef.get(),
    ]);

    if (!businessDoc.exists || !walletDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "Business wallet not found.",
      });
    }

    const business = businessDoc.data();
    const wallet = walletDoc.data();

    if (
      business.ownerId !== ownerId ||
      business.status !== "active" ||
      wallet.ownerId !== ownerId ||
      wallet.businessId !== businessId
    ) {
      return res.status(403).json({
        success: false,
        message: "Business wallet access is not authorized.",
      });
    }

    const balance = Number(wallet.balance);

    if (!Number.isFinite(balance) || balance < 0) {
      return res.status(500).json({
        success: false,
        message: "Business wallet balance is invalid.",
      });
    }

    return res.status(200).json({
      success: true,
      business: {
        businessId,
        businessName: business.businessName || "",
        currency: wallet.currency || business.currency || "USD",
      },
      wallet: {
        balance,
        currency: wallet.currency || business.currency || "USD",
      },
    });
  } catch (error) {
    console.error("getBusinessWallet failed:", error);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: "Unable to retrieve business wallet information.",
    });
  }
});

app.get("/getBusinessSales", authenticate, async (req, res) => {
  try {
    const user = req.authUser;
    const db = getDb();

    const profileDoc = await db.collection("users").doc(user.uid).get();
    const profile = profileDoc.exists ? profileDoc.data() : {};

    let businessId;
    let ownerId;
    const isStaff = profile.role === "staff";

    if (isStaff) {
      businessId = profile.businessId;
      ownerId = profile.ownerId;

      if (!businessId || !ownerId) {
        return res.status(403).json({
          success: false,
          message: "Staff business information is incomplete.",
        });
      }

      const businessRef = db.collection("businesses").doc(businessId);
      const staffRef = businessRef.collection("staff").doc(user.uid);

      const [businessDoc, staffDoc] = await Promise.all([
        businessRef.get(),
        staffRef.get(),
      ]);

      if (!businessDoc.exists || !staffDoc.exists) {
        return res.status(403).json({
          success: false,
          message: "Staff business access could not be verified.",
        });
      }

      const business = businessDoc.data();
      const staff = staffDoc.data();

      if (
        staff.status !== "active" ||
        staff.role !== "staff" ||
        staff.businessId !== businessId ||
        staff.ownerId !== ownerId ||
        business.ownerId !== ownerId ||
        business.status !== "active"
      ) {
        return res.status(403).json({
          success: false,
          message: "Your staff or business access is inactive.",
        });
      }
    } else {
      businessId = user.uid;
      ownerId = user.uid;

      const [approvalDoc, businessDoc] = await Promise.all([
        db.collection("bossApprovals").doc(user.uid).get(),
        db.collection("businesses").doc(user.uid).get(),
      ]);

      if (!approvalDoc.exists || approvalDoc.data().status !== "approved") {
        return res.status(403).json({
          success: false,
          message: "Boss access has not been approved.",
        });
      }

      if (
        !businessDoc.exists ||
        businessDoc.data().ownerId !== ownerId ||
        businessDoc.data().status !== "active"
      ) {
        return res.status(403).json({
          success: false,
          message: "Business access is not authorized.",
        });
      }
    }

    let salesQuery = db
      .collection("businessTransactions")
      .where("businessId", "==", businessId);

    if (isStaff) {
      salesQuery = salesQuery.where("staffId", "==", user.uid);
    }

    const salesSnapshot = await salesQuery
      .orderBy("date", "desc")
      .limit(50)
      .get();

    const sales = salesSnapshot.docs.map((doc) => {
      const sale = doc.data();
      const date = sale.date;

      return {
        id: doc.id,
        customerName: sale.customerName || "",
        staffName: sale.staffName || "",
        sellerType: sale.sellerType || "staff",
        amount: Number(sale.amount) || 0,
        currency: sale.currency || "USD",
        paymentMethod: sale.paymentMethod || "",
        status: sale.status || "",
        date:
          date && typeof date.toDate === "function"
            ? date.toDate().toISOString()
            : null,
      };
    });

    return res.status(200).json({
      success: true,
      businessId,
      sales,
    });
  } catch (error) {
    console.error("getBusinessSales failed:", error);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: "Unable to retrieve business sales.",
    });
  }
});

// Retrieve outgoing Business Wallet transfers.
// Boss-only: these are transfers, not business sales.
app.get("/getBusinessWalletTransfers", authenticate, async (req, res) => {
  try {
    const user = req.authUser;
    const db = getDb();

    const profileDoc = await db.collection("users").doc(user.uid).get();
    const profile = profileDoc.exists ? profileDoc.data() : {};

    // Staff must not access the Boss's Business Wallet transfers.
    if (profile.role === "staff") {
      return res.status(403).json({
        success: false,
        message: "Only the Boss can access Business Wallet transfers.",
      });
    }

    const bossUid = user.uid;

    const [approvalDoc, businessDoc] = await Promise.all([
      db.collection("bossApprovals").doc(bossUid).get(),
      db.collection("businesses").doc(bossUid).get(),
    ]);

    if (!approvalDoc.exists || approvalDoc.data().status !== "approved") {
      return res.status(403).json({
        success: false,
        message: "Boss access has not been approved.",
      });
    }

    if (
      !businessDoc.exists ||
      businessDoc.data().ownerId !== bossUid ||
      businessDoc.data().status !== "active"
    ) {
      return res.status(403).json({
        success: false,
        message: "Business access is not authorized.",
      });
    }

    const snapshot = await db
      .collection("businessWalletTransactions")
      .where("businessId", "==", bossUid)
      .orderBy("date", "desc")
      .limit(50)
      .get();

    const transfers = snapshot.docs.map((doc) => {
      const transfer = doc.data();
      const date = transfer.date;

      return {
        id: doc.id,
        recipientName: transfer.recipientName || "",
        recipientUid: transfer.recipientUid || "",
        recipientAccountNumber: transfer.recipientAccountNumber || "",
        amount: Number(transfer.amount) || 0,
        currency: transfer.currency || "USD",
        type: transfer.type || "",
        paymentMethod: transfer.paymentMethod || "",
        status: transfer.status || "",
        date:
          date && typeof date.toDate === "function"
            ? date.toDate().toISOString()
            : null,
      };
    });

    return res.status(200).json({
      success: true,
      businessId: bossUid,
      transfers,
    });
  } catch (error) {
    console.error("getBusinessWalletTransfers failed:", error);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: "Unable to retrieve Business Wallet transfers.",
    });
  }
});

// Return verified business and staff names for an authenticated customer scanning a Business QR.
app.get("/getBusinessPaymentDetails", authenticate, async (req, res) => {
  try {
    const businessId = req.query.businessId;
    const staffId = req.query.staffId;

    if (
      typeof businessId !== "string" ||
      typeof staffId !== "string" ||
      !businessId.trim() ||
      !staffId.trim() ||
      businessId.length > 128 ||
      staffId.length > 128 ||
      businessId.includes("/") ||
      staffId.includes("/")
    ) {
      return res.status(400).json({
        success: false,
        message: "Invalid business or seller information.",
      });
    }

    const db = getDb();
    const businessRef = db.collection("businesses").doc(businessId);
    const isBossSeller = staffId === businessId;

    const [businessDoc, staffDoc, sellerProfileDoc, approvalDoc] =
      await Promise.all([
        businessRef.get(),
        isBossSeller
          ? Promise.resolve(null)
          : businessRef.collection("staff").doc(staffId).get(),
        db.collection("users").doc(staffId).get(),
        db.collection("bossApprovals").doc(businessId).get(),
      ]);

    if (
      !businessDoc.exists ||
      !sellerProfileDoc.exists ||
      !approvalDoc.exists ||
      (!isBossSeller && !staffDoc.exists)
    ) {
      return res.status(404).json({
        success: false,
        message: "Business or seller could not be verified.",
      });
    }

    const business = businessDoc.data();
    const sellerProfile = sellerProfileDoc.data();

    if (
      approvalDoc.data().status !== "approved" ||
      business.ownerId !== businessId ||
      business.status !== "active"
    ) {
      return res.status(403).json({
        success: false,
        message: "Business access is not active.",
      });
    }

    let sellerName = "";

    if (isBossSeller) {
      if (sellerProfile.role === "staff") {
        return res.status(403).json({
          success: false,
          message: "Business owner access could not be verified.",
        });
      }

      sellerName = String(
        sellerProfile.fullName || sellerProfile.displayName || "",
      ).trim();
    } else {
      const staff = staffDoc.data();

      if (
        staff.staffUid !== staffId ||
        staff.role !== "staff" ||
        staff.status !== "active" ||
        staff.businessId !== businessId ||
        staff.ownerId !== businessId ||
        sellerProfile.role !== "staff" ||
        sellerProfile.businessId !== businessId ||
        sellerProfile.ownerId !== businessId
      ) {
        return res.status(403).json({
          success: false,
          message: "Business or staff access is not active.",
        });
      }

      sellerName = String(sellerProfile.fullName || staff.name || "").trim();
    }

    const businessName = String(business.businessName || "").trim();

    if (!businessName || !sellerName) {
      return res.status(409).json({
        success: false,
        message: "Verified business or seller name is missing.",
      });
    }

    return res.status(200).json({
      success: true,
      business: {
        businessId,
        businessName,
        currency: business.currency || "USD",
      },
      staff: {
        staffId,
        staffName: sellerName,
      },
    });
  } catch (error) {
    console.error("getBusinessPaymentDetails failed:", error);

    return res.status(500).json({
      success: false,
      message: "Unable to verify business payment details.",
    });
  }
});

app.post("/payBusiness", authenticate, async (req, res) => {
  try {
    const db = getDb();
    const payerUid = req.authUser.uid;

    const { businessId, staffId, amount, pin, requestId } = req.body || {};

    // ----------------------------------------------------------
    // VALIDATE REQUEST
    // ----------------------------------------------------------

    if (
      typeof businessId !== "string" ||
      !businessId.trim() ||
      typeof staffId !== "string" ||
      !staffId.trim() ||
      typeof requestId !== "string" ||
      !requestId.trim() ||
      requestId.length > 200 ||
      requestId.includes("/")
    ) {
      return res.status(400).json({
        success: false,
        message: "Invalid business payment information.",
      });
    }
    const normalizedRequestId = requestId.trim();
    const isBossSeller = staffId.trim() === businessId.trim();

    if (
      typeof amount !== "number" ||
      !Number.isFinite(amount) ||
      amount < 1 ||
      amount > 50000 ||
      Math.abs(amount * 100 - Math.round(amount * 100)) > 0.000001
    ) {
      return res.status(400).json({
        success: false,
        message: "Payment amount must be between $1 and $50,000.",
      });
    }

    if (typeof pin !== "string" || !/^\d{6}$/.test(pin)) {
      return res.status(400).json({
        success: false,
        message: "Please enter your valid six-digit Transfer PIN.",
      });
    }

    const amountCents = Math.round(amount * 100);
    const amountValue = amountCents / 100;

    // ----------------------------------------------------------
    // FIRESTORE REFERENCES
    // ----------------------------------------------------------

    const payerProfileRef = db.collection("users").doc(payerUid);
    const payerWalletRef = db.collection("wallets").doc(payerUid);

    const businessRef = db.collection("businesses").doc(businessId);
    const staffProfileRef = db.collection("users").doc(staffId);

    const staffMembershipRef = businessRef.collection("staff").doc(staffId);

    const businessWalletRef = db.collection("businessWallets").doc(businessId);

    const approvalRef = db.collection("bossApprovals").doc(businessId);

    const requestKey = crypto
      .createHash("sha256")
      .update(`${payerUid}:${normalizedRequestId}`, "utf8")
      .digest("hex");

    const requestRef = db.collection("businessPaymentRequests").doc(requestKey);

    const attemptsRef = db.collection("transferPinAttempts").doc(payerUid);

    const customerTransactionRef = db.collection("transactions").doc();

    const businessTransactionRef = db.collection("businessTransactions").doc();

    const dayRange = getCambodiaDayRange();

    const dailyQuery = db
      .collection("transactions")
      .where("userId", "==", payerUid)
      .where("date", ">=", Timestamp.fromDate(dayRange.start))
      .where("date", "<", Timestamp.fromDate(dayRange.end));

    // ----------------------------------------------------------
    // ATOMIC PAYMENT
    // ----------------------------------------------------------

    const result = await db.runTransaction(async (transaction) => {
      // All reads happen before any writes.
      const [
        payerProfileDoc,
        payerWalletDoc,
        businessDoc,
        staffProfileDoc,
        staffMembershipDoc,
        businessWalletDoc,
        approvalDoc,
        requestDoc,
        attemptsDoc,
        dailyTransactions,
      ] = await Promise.all([
        transaction.get(payerProfileRef),
        transaction.get(payerWalletRef),
        transaction.get(businessRef),
        transaction.get(staffProfileRef),
        transaction.get(staffMembershipRef),
        transaction.get(businessWalletRef),
        transaction.get(approvalRef),
        transaction.get(requestRef),
        transaction.get(attemptsRef),
        transaction.get(dailyQuery),
      ]);

      // --------------------------------------------------------
      // IDEMPOTENCY: PREVENT DUPLICATE CHARGES
      // --------------------------------------------------------

      if (requestDoc.exists) {
        const previous = requestDoc.data();

        const sameRequest =
          previous.payerUid === payerUid &&
          previous.businessId === businessId &&
          previous.staffId === staffId &&
          previous.amountCents === amountCents;

        if (!sameRequest || previous.status !== "completed") {
          return { kind: "request_conflict" };
        }

        return {
          kind: "success",
          duplicate: true,
          paymentId: previous.paymentId,
          amount: amountValue,
          businessName: previous.businessName || "",
        };
      }

      // --------------------------------------------------------
      // PIN LOCKOUT CHECK
      // --------------------------------------------------------

      const attempts = attemptsDoc.exists ? attemptsDoc.data() : {};

      const nowMs = Date.now();

      const lockedUntilValue = attempts.lockedUntil;

      const lockedUntilMs =
        lockedUntilValue && typeof lockedUntilValue.toMillis === "function"
          ? lockedUntilValue.toMillis()
          : lockedUntilValue instanceof Date
            ? lockedUntilValue.getTime()
            : 0;

      if (lockedUntilMs > nowMs) {
        return {
          kind: "pin_locked",
          retryAfterSeconds: Math.ceil((lockedUntilMs - nowMs) / 1000),
        };
      }

      let failedAttempts = Number(attempts.failedAttempts) || 0;

      if (lockedUntilMs > 0 && lockedUntilMs <= nowMs) {
        failedAttempts = 0;
      }

      // --------------------------------------------------------
      // VERIFY CUSTOMER AND BUSINESS RECORDS
      // --------------------------------------------------------

      if (
        !payerProfileDoc.exists ||
        !payerWalletDoc.exists ||
        !businessDoc.exists ||
        !staffProfileDoc.exists ||
        (!isBossSeller && !staffMembershipDoc.exists) ||
        !businessWalletDoc.exists ||
        !approvalDoc.exists ||
        approvalDoc.data().status !== "approved"
      ) {
        return { kind: "access_denied" };
      }

      const payerProfile = payerProfileDoc.data();
      const payerWallet = payerWalletDoc.data();
      // Reject payments from disabled customer accounts.
      if (payerProfile.accountDisabled === true) {
        return { kind: "account_disabled" };
      }

      const business = businessDoc.data();
      const staffProfile = staffProfileDoc.data();
      const staffMembership = staffMembershipDoc.exists
        ? staffMembershipDoc.data()
        : {};
      const businessWallet = businessWalletDoc.data();

      // --------------------------------------------------------
      // VERIFY ACTIVE STAFF MEMBERSHIP
      // --------------------------------------------------------

      const validSeller = isBossSeller
        ? staffProfile.role !== "staff"
        : staffProfile.role === "staff" &&
          staffProfile.businessId === businessId &&
          staffProfile.ownerId === business.ownerId &&
          staffMembership.staffUid === staffId &&
          staffMembership.role === "staff" &&
          staffMembership.status === "active" &&
          staffMembership.businessId === businessId &&
          staffMembership.ownerId === business.ownerId;

      if (
        business.businessId !== businessId ||
        business.status !== "active" ||
        business.ownerId !== businessId ||
        !validSeller
      ) {
        return { kind: "access_denied" };
      }

      if (
        businessWallet.businessId !== businessId ||
        businessWallet.ownerId !== business.ownerId
      ) {
        return { kind: "wallet_invalid" };
      }

      // --------------------------------------------------------
      // VERIFY CURRENCY
      // --------------------------------------------------------

      const payerCurrency = String(payerWallet.currency || "USD").toUpperCase();

      const businessCurrency = String(
        businessWallet.currency || business.currency || "USD",
      ).toUpperCase();

      if (payerCurrency !== "USD" || businessCurrency !== "USD") {
        return { kind: "currency_mismatch" };
      }

      // --------------------------------------------------------
      // VERIFY TRANSFER PIN ON THE SERVER
      // --------------------------------------------------------

      const storedHash = payerProfile.transferPinHash;

      if (
        payerProfile.transferPinSet !== true ||
        typeof storedHash !== "string" ||
        !/^[a-fA-F0-9]{64}$/.test(storedHash)
      ) {
        return { kind: "pin_not_set" };
      }

      const enteredHash = crypto
        .createHash("sha256")
        .update(pin, "utf8")
        .digest();

      const storedHashBuffer = Buffer.from(storedHash, "hex");

      const pinMatches = crypto.timingSafeEqual(enteredHash, storedHashBuffer);

      if (!pinMatches) {
        failedAttempts += 1;

        const shouldLock = failedAttempts >= 5;

        const newLockedUntil = shouldLock
          ? new Date(nowMs + 15 * 60 * 1000)
          : null;

        transaction.set(attemptsRef, {
          failedAttempts,
          lockedUntil: newLockedUntil,
          updatedAt: FieldValue.serverTimestamp(),
        });

        return {
          kind: shouldLock ? "pin_locked" : "pin_invalid",
          retryAfterSeconds: shouldLock ? 900 : 0,
          remainingAttempts: shouldLock ? 0 : 5 - failedAttempts,
        };
      }

      // --------------------------------------------------------
      // VERIFY WALLETS
      // --------------------------------------------------------

      const payerBalance = Number(payerWallet.balance);
      const businessBalance = Number(businessWallet.balance);

      if (
        !Number.isFinite(payerBalance) ||
        payerBalance < 0 ||
        !Number.isFinite(businessBalance) ||
        businessBalance < 0
      ) {
        return { kind: "wallet_invalid" };
      }

      const payerBalanceCents = Math.round(payerBalance * 100);
      const businessBalanceCents = Math.round(businessBalance * 100);

      if (payerBalanceCents < amountCents) {
        return { kind: "insufficient_balance" };
      }

      // --------------------------------------------------------
      // CHECK CAMBODIA DAILY TRANSFER LIMIT
      // --------------------------------------------------------

      let historyTotalCents = 0;

      for (const doc of dailyTransactions.docs) {
        const data = doc.data();

        const status = String(data.status || "").toLowerCase();
        const type = String(data.type || "").toLowerCase();
        const title = String(data.title || "");

        if (
          status === "completed" &&
          type === "expense" &&
          title.startsWith("Sent to")
        ) {
          const transactionAmount = Number(data.amount);

          if (Number.isFinite(transactionAmount)) {
            historyTotalCents += Math.round(Math.abs(transactionAmount) * 100);
          }
        }
      }

      const storedDailyTotal =
        payerWallet.transferDailyDate === dayRange.dayKey
          ? Number(payerWallet.transferDailyTotal) || 0
          : 0;

      const storedDailyTotalCents = Math.max(
        0,
        Math.round(storedDailyTotal * 100),
      );

      const todayTotalCents = Math.max(
        storedDailyTotalCents,
        historyTotalCents,
      );

      const dailyLimitCents = 50000 * 100;

      if (todayTotalCents + amountCents > dailyLimitCents) {
        return { kind: "daily_limit" };
      }

      // --------------------------------------------------------
      // PREPARE BUSINESS SALE DETAILS
      // --------------------------------------------------------

      const businessName = String(business.businessName || "").trim();

      if (!businessName) {
        return { kind: "business_invalid" };
      }

      const staffName = String(
        isBossSeller
          ? staffProfile.fullName || staffProfile.displayName || ""
          : staffProfile.fullName || staffMembership.name || "",
      ).trim();

      const customerName = String(payerProfile.fullName || "");

      // --------------------------------------------------------
      // WRITE BOTH WALLETS
      // --------------------------------------------------------

      transaction.update(payerWalletRef, {
        balance: (payerBalanceCents - amountCents) / 100,
        transferDailyDate: dayRange.dayKey,
        transferDailyTotal: (todayTotalCents + amountCents) / 100,
        updatedAt: FieldValue.serverTimestamp(),
      });

      transaction.update(businessWalletRef, {
        balance: (businessBalanceCents + amountCents) / 100,
        updatedAt: FieldValue.serverTimestamp(),
      });

      // --------------------------------------------------------
      // CUSTOMER PERSONAL TRANSACTION HISTORY
      // --------------------------------------------------------

      transaction.set(customerTransactionRef, {
        userId: payerUid,
        walletId: payerWallet.walletId || "",
        title: `Sent to ${businessName}`,
        amount: -amountValue,
        type: "Expense",
        method: "Business QR Payment",
        status: "Completed",
        date: FieldValue.serverTimestamp(),
        relatedBusinessId: businessId,
        relatedStaffId: staffId,
      });

      // --------------------------------------------------------
      // SEPARATE BUSINESS SALES HISTORY
      // --------------------------------------------------------

      transaction.set(businessTransactionRef, {
        businessId,
        ownerId: business.ownerId,
        businessName,
        staffId,
        staffName,
        staffEmail: staffProfile.email || staffMembership.email || "",
        sellerType: isBossSeller ? "boss" : "staff",
        customerId: payerUid,
        customerName,
        customerEmail: payerProfile.email || req.authUser.email || "",
        amount: amountValue,
        currency: "USD",
        type: "business_payment",
        paymentMethod: "Business QR Payment",
        status: "completed",
        date: FieldValue.serverTimestamp(),
        createdAt: FieldValue.serverTimestamp(),
        requestId: normalizedRequestId,
      });

      // --------------------------------------------------------
      // RESET PIN ATTEMPTS AFTER SUCCESS
      // --------------------------------------------------------

      transaction.set(attemptsRef, {
        failedAttempts: 0,
        lockedUntil: null,
        updatedAt: FieldValue.serverTimestamp(),
      });

      // --------------------------------------------------------
      // SAVE IDEMPOTENCY RECORD
      // --------------------------------------------------------

      transaction.create(requestRef, {
        requestId: normalizedRequestId,
        payerUid,
        businessId,
        staffId,
        amountCents,
        amount: amountValue,
        businessName,
        status: "completed",
        paymentId: businessTransactionRef.id,
        customerTransactionId: customerTransactionRef.id,
        createdAt: FieldValue.serverTimestamp(),
      });

      return {
        kind: "success",
        duplicate: false,
        paymentId: businessTransactionRef.id,
        amount: amountValue,
        businessName,
      };
    });

    // ----------------------------------------------------------
    // HANDLE TRANSACTION RESULT
    // ----------------------------------------------------------

    if (result.kind === "success") {
      return res.status(200).json({
        success: true,
        duplicate: result.duplicate,
        paymentId: result.paymentId,
        amount: result.amount,
        businessName: result.businessName,
        message: "Business payment completed successfully.",
      });
    }

    const responses = {
      account_disabled: [
        403,
        "Your account is disabled. Please contact the administrator.",
      ],
      request_conflict: [409, "Payment request ID has already been used."],
      pin_locked: [
        429,
        "Transfer PIN is temporarily locked. Please try again later.",
      ],
      pin_invalid: [401, "Incorrect Transfer PIN."],
      pin_not_set: [
        400,
        "Please set up your Transfer PIN before making payments.",
      ],
      access_denied: [
        403,
        "Business or staff payment access could not be verified.",
      ],
      wallet_invalid: [500, "Wallet information is invalid."],
      currency_mismatch: [400, "Payment currency is not supported."],
      insufficient_balance: [400, "Insufficient personal wallet balance."],
      daily_limit: [400, "Your daily transfer limit would be exceeded."],
      business_invalid: [500, "Business information is invalid."],
    };

    const [statusCode, message] = responses[result.kind] || [
      500,
      "Unable to process business payment.",
    ];

    return res.status(statusCode).json({
      success: false,
      message,
      ...(result.remainingAttempts !== undefined
        ? { remainingAttempts: result.remainingAttempts }
        : {}),
      ...(result.retryAfterSeconds
        ? { retryAfterSeconds: result.retryAfterSeconds }
        : {}),
    });
  } catch (error) {
    console.error("payBusiness failed:", error.message);

    return res.status(error.statusCode || 500).json({
      success: false,
      message: "Unable to process business payment.",
    });
  }
});

app.post(
  "/transferBusinessWalletToPersonal",
  authenticate,
  async (req, res) => {
    try {
      const db = getDb();
      const bossUid = req.authUser.uid;

      const { recipientUid, amount, pin, requestId } = req.body || {};

      // ----------------------------------------------------------
      // VALIDATE REQUEST
      // ----------------------------------------------------------

      if (
        typeof recipientUid !== "string" ||
        !recipientUid.trim() ||
        recipientUid.includes("/") ||
        typeof requestId !== "string" ||
        !requestId.trim() ||
        requestId.length > 200 ||
        requestId.includes("/")
      ) {
        return res.status(400).json({
          success: false,
          message: "Invalid transfer information.",
        });
      }

      const normalizedRecipientUid = recipientUid.trim();
      const normalizedRequestId = requestId.trim();

      if (
        typeof amount !== "number" ||
        !Number.isFinite(amount) ||
        amount < 1 ||
        amount > 50000 ||
        Math.abs(amount * 100 - Math.round(amount * 100)) > 0.000001
      ) {
        return res.status(400).json({
          success: false,
          message: "Transfer amount must be between $1 and $50,000.",
        });
      }

      if (typeof pin !== "string" || !/^\d{6}$/.test(pin)) {
        return res.status(400).json({
          success: false,
          message: "Please enter your valid six-digit Transfer PIN.",
        });
      }

      // Verify that the recipient's Firebase account exists and is active.
      let recipientAuthUser;

      try {
        recipientAuthUser = await getAuth().getUser(normalizedRecipientUid);
      } catch (error) {
        if (error.code === "auth/user-not-found") {
          return res.status(404).json({
            success: false,
            message: "Recipient account was not found.",
          });
        }

        throw error;
      }

      if (recipientAuthUser.disabled) {
        return res.status(403).json({
          success: false,
          message: "Recipient account is disabled.",
        });
      }

      const amountCents = Math.round(amount * 100);
      const amountValue = amountCents / 100;

      // ----------------------------------------------------------
      // FIRESTORE REFERENCES
      // ----------------------------------------------------------

      const bossProfileRef = db.collection("users").doc(bossUid);
      const businessRef = db.collection("businesses").doc(bossUid);
      const approvalRef = db.collection("bossApprovals").doc(bossUid);

      const businessWalletRef = db.collection("businessWallets").doc(bossUid);

      const recipientProfileRef = db
        .collection("users")
        .doc(normalizedRecipientUid);

      const recipientWalletRef = db
        .collection("wallets")
        .doc(normalizedRecipientUid);

      const attemptsRef = db.collection("transferPinAttempts").doc(bossUid);

      const requestKey = crypto
        .createHash("sha256")
        .update(`${bossUid}:${normalizedRequestId}`, "utf8")
        .digest("hex");

      const requestRef = db
        .collection("businessWalletTransferRequests")
        .doc(requestKey);

      const businessTransactionRef = db
        .collection("businessWalletTransactions")
        .doc();

      const recipientTransactionRef = db.collection("transactions").doc();

      // ----------------------------------------------------------
      // ATOMIC TRANSFER
      // ----------------------------------------------------------

      const result = await db.runTransaction(async (transaction) => {
        // Read all documents before writing.
        const [
          bossProfileDoc,
          businessDoc,
          approvalDoc,
          businessWalletDoc,
          recipientProfileDoc,
          recipientWalletDoc,
          attemptsDoc,
          requestDoc,
        ] = await Promise.all([
          transaction.get(bossProfileRef),
          transaction.get(businessRef),
          transaction.get(approvalRef),
          transaction.get(businessWalletRef),
          transaction.get(recipientProfileRef),
          transaction.get(recipientWalletRef),
          transaction.get(attemptsRef),
          transaction.get(requestRef),
        ]);

        // --------------------------------------------------------
        // VERIFY BOSS AND BUSINESS ACCESS
        // --------------------------------------------------------

        if (
          !bossProfileDoc.exists ||
          !businessDoc.exists ||
          !approvalDoc.exists ||
          !businessWalletDoc.exists ||
          !recipientProfileDoc.exists ||
          !recipientWalletDoc.exists
        ) {
          return { kind: "record_not_found" };
        }

        const bossProfile = bossProfileDoc.data();
        const business = businessDoc.data();
        const approval = approvalDoc.data();
        const businessWallet = businessWalletDoc.data();
        const recipientProfile = recipientProfileDoc.data();
        const recipientWallet = recipientWalletDoc.data();

        // Reject transfers to disabled personal accounts.
        if (
          recipientProfile.accountDisabled === true ||
          recipientWallet.isDisabled === true
        ) {
          return { kind: "recipient_disabled" };
        }

        // This endpoint is exclusively for the Boss.
        if (
          bossProfile.role === "staff" ||
          business.ownerId !== bossUid ||
          business.businessId !== bossUid ||
          business.status !== "active" ||
          approval.status !== "approved"
        ) {
          return { kind: "access_denied" };
        }

        // Verify the Business Wallet belongs to this Boss.
        if (
          businessWallet.businessId !== bossUid ||
          businessWallet.ownerId !== bossUid
        ) {
          return { kind: "wallet_invalid" };
        }

        // --------------------------------------------------------
        // PIN LOCKOUT CHECK
        // --------------------------------------------------------

        const attempts = attemptsDoc.exists ? attemptsDoc.data() : {};

        const nowMs = Date.now();
        const lockedUntilValue = attempts.lockedUntil;

        const lockedUntilMs =
          lockedUntilValue && typeof lockedUntilValue.toMillis === "function"
            ? lockedUntilValue.toMillis()
            : lockedUntilValue instanceof Date
              ? lockedUntilValue.getTime()
              : 0;

        if (lockedUntilMs > nowMs) {
          return {
            kind: "pin_locked",
            retryAfterSeconds: Math.ceil((lockedUntilMs - nowMs) / 1000),
          };
        }

        let failedAttempts = Number(attempts.failedAttempts) || 0;

        if (lockedUntilMs > 0 && lockedUntilMs <= nowMs) {
          failedAttempts = 0;
        }

        // --------------------------------------------------------
        // VERIFY TRANSFER PIN
        // --------------------------------------------------------

        const storedHash = bossProfile.transferPinHash;

        if (
          bossProfile.transferPinSet !== true ||
          typeof storedHash !== "string" ||
          !/^[a-fA-F0-9]{64}$/.test(storedHash)
        ) {
          return { kind: "pin_not_set" };
        }

        const enteredHash = crypto
          .createHash("sha256")
          .update(pin, "utf8")
          .digest();

        const storedHashBuffer = Buffer.from(storedHash, "hex");

        const pinMatches = crypto.timingSafeEqual(
          enteredHash,
          storedHashBuffer,
        );

        if (!pinMatches) {
          failedAttempts += 1;

          const shouldLock = failedAttempts >= 5;

          const newLockedUntil = shouldLock
            ? new Date(nowMs + 15 * 60 * 1000)
            : null;

          transaction.set(attemptsRef, {
            failedAttempts,
            lockedUntil: newLockedUntil,
            updatedAt: FieldValue.serverTimestamp(),
          });

          return {
            kind: shouldLock ? "pin_locked" : "pin_invalid",
            retryAfterSeconds: shouldLock ? 900 : 0,
            remainingAttempts: shouldLock ? 0 : 5 - failedAttempts,
          };
        }

        // --------------------------------------------------------
        // IDEMPOTENCY
        // --------------------------------------------------------

        if (requestDoc.exists) {
          const previous = requestDoc.data();

          const sameRequest =
            previous.bossUid === bossUid &&
            previous.recipientUid === normalizedRecipientUid &&
            previous.amountCents === amountCents;

          if (!sameRequest || previous.status !== "completed") {
            return { kind: "request_conflict" };
          }

          return {
            kind: "success",
            duplicate: true,
            transferId: previous.transferId,
            amount: amountValue,
            businessName: previous.businessName || "",
            recipientName: previous.recipientName || "",
          };
        }

        // --------------------------------------------------------
        // VERIFY CURRENCY AND BALANCES
        // --------------------------------------------------------

        const businessCurrency = String(
          businessWallet.currency || business.currency || "USD",
        ).toUpperCase();

        const recipientCurrency = String(
          recipientWallet.currency || "USD",
        ).toUpperCase();

        if (businessCurrency !== "USD" || recipientCurrency !== "USD") {
          return { kind: "currency_mismatch" };
        }

        const businessBalance = Number(businessWallet.balance);
        const recipientBalance = Number(recipientWallet.balance);

        if (
          !Number.isFinite(businessBalance) ||
          businessBalance < 0 ||
          !Number.isFinite(recipientBalance) ||
          recipientBalance < 0
        ) {
          return { kind: "wallet_invalid" };
        }

        const businessBalanceCents = Math.round(businessBalance * 100);
        const recipientBalanceCents = Math.round(recipientBalance * 100);

        if (businessBalanceCents < amountCents) {
          return { kind: "insufficient_balance" };
        }

        const businessName =
          typeof business.businessName === "string" &&
          business.businessName.trim()
            ? business.businessName.trim()
            : "";

        const recipientName =
          typeof recipientProfile.fullName === "string" &&
          recipientProfile.fullName.trim()
            ? recipientProfile.fullName.trim()
            : "";

        if (!businessName || !recipientName) {
          return { kind: "profile_invalid" };
        }

        // --------------------------------------------------------
        // UPDATE BOTH WALLETS
        // --------------------------------------------------------

        transaction.update(businessWalletRef, {
          balance: (businessBalanceCents - amountCents) / 100,
          updatedAt: FieldValue.serverTimestamp(),
        });

        // Update only these fields; preserve walletId and other data.
        transaction.update(recipientWalletRef, {
          balance: (recipientBalanceCents + amountCents) / 100,
          updatedAt: FieldValue.serverTimestamp(),
        });

        // --------------------------------------------------------
        // BUSINESS WALLET TRANSFER HISTORY
        // Not a business sale.
        // --------------------------------------------------------

        transaction.set(businessTransactionRef, {
          businessId: bossUid,
          ownerId: bossUid,
          businessName,
          recipientUid: normalizedRecipientUid,
          recipientName,
          recipientEmail: recipientProfile.email || "",
          recipientAccountNumber: recipientProfile.accountNumber || "",
          amount: amountValue,
          currency: "USD",
          type: "business_wallet_transfer_out",
          paymentMethod: "Business Wallet Transfer",
          status: "completed",
          date: FieldValue.serverTimestamp(),
          createdAt: FieldValue.serverTimestamp(),
          requestId: normalizedRequestId,
        });

        // --------------------------------------------------------
        // RECIPIENT PERSONAL WALLET HISTORY
        // --------------------------------------------------------

        transaction.set(recipientTransactionRef, {
          userId: normalizedRecipientUid,
          walletId: recipientWallet.walletId || "",
          title: `Received from ${businessName}`,
          amount: amountValue,
          type: "Income",
          method: "Business Wallet Transfer",
          status: "Completed",
          date: FieldValue.serverTimestamp(),
          relatedBusinessId: bossUid,
          relatedBusinessName: businessName,
          relatedUserId: bossUid,
        });

        // --------------------------------------------------------
        // RESET PIN ATTEMPTS
        // --------------------------------------------------------

        transaction.set(attemptsRef, {
          failedAttempts: 0,
          lockedUntil: null,
          updatedAt: FieldValue.serverTimestamp(),
        });

        // --------------------------------------------------------
        // SAVE IDEMPOTENCY RECORD
        // --------------------------------------------------------

        transaction.create(requestRef, {
          requestId: normalizedRequestId,
          bossUid,
          recipientUid: normalizedRecipientUid,
          amountCents,
          amount: amountValue,
          businessName,
          recipientName,
          status: "completed",
          transferId: businessTransactionRef.id,
          recipientTransactionId: recipientTransactionRef.id,
          createdAt: FieldValue.serverTimestamp(),
        });

        return {
          kind: "success",
          duplicate: false,
          transferId: businessTransactionRef.id,
          amount: amountValue,
          businessName,
          recipientName,
        };
      });

      // ----------------------------------------------------------
      // HANDLE RESULT
      // ----------------------------------------------------------

      if (result.kind === "success") {
        return res.status(200).json({
          success: true,
          duplicate: result.duplicate,
          transferId: result.transferId,
          amount: result.amount,
          businessName: result.businessName,
          recipientName: result.recipientName,
          message: "Business Wallet transfer completed successfully.",
        });
      }

      const responses = {
        recipient_disabled: [403, "The recipient account is disabled."],
        request_conflict: [409, "Transfer request ID has already been used."],
        pin_locked: [
          429,
          "Transfer PIN is temporarily locked. Please try again later.",
        ],
        pin_invalid: [401, "Incorrect Transfer PIN."],
        pin_not_set: [
          400,
          "Please set up your Transfer PIN before transferring.",
        ],
        access_denied: [
          403,
          "Only the approved Boss can transfer from this Business Wallet.",
        ],
        record_not_found: [
          404,
          "Business Wallet or recipient account was not found.",
        ],
        wallet_invalid: [500, "Wallet information is invalid."],
        currency_mismatch: [400, "Transfer currency is not supported."],
        insufficient_balance: [400, "Insufficient Business Wallet balance."],
        profile_invalid: [
          400,
          "Business or recipient profile information is incomplete.",
        ],
      };

      const [statusCode, message] = responses[result.kind] || [
        500,
        "Unable to process Business Wallet transfer.",
      ];

      return res.status(statusCode).json({
        success: false,
        message,
        ...(result.remainingAttempts !== undefined
          ? { remainingAttempts: result.remainingAttempts }
          : {}),
        ...(result.retryAfterSeconds
          ? { retryAfterSeconds: result.retryAfterSeconds }
          : {}),
      });
    } catch (error) {
      console.error("transferBusinessWalletToPersonal failed:", error.message);

      return res.status(error.statusCode || 500).json({
        success: false,
        message: "Unable to process Business Wallet transfer.",
      });
    }
  },
);

app.post("/admin/updateUserProfile", authenticate, async (req, res) => {
  try {
    if (req.authUser.isAdmin !== true) {
      return res.status(403).json({
        success: false,
        message: "Admin access required.",
      });
    }

    const { uid, fullName, phone, accountNumber } = req.body || {};

    if (
      typeof uid !== "string" ||
      !uid.trim() ||
      uid.includes("/") ||
      typeof fullName !== "string" ||
      !fullName.trim() ||
      fullName.trim().length > 100 ||
      typeof phone !== "string" ||
      phone.trim().length > 30 ||
      (accountNumber !== undefined &&
        (typeof accountNumber !== "string" ||
          !/^[1-9]\d*$/.test(accountNumber.trim()) ||
          !Number.isSafeInteger(Number(accountNumber.trim()))))
    ) {
      return res.status(400).json({
        success: false,
        message: "Invalid user information.",
      });
    }

    const db = getDb();
    const userRef = db.collection("users").doc(uid.trim());
    const userDoc = await userRef.get();

    if (!userDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "User not found.",
      });
    }

    if (accountNumber !== undefined) {
      const parsedAccountNumber = Number(accountNumber.trim());

      const [numericDuplicates, stringDuplicates] = await Promise.all([
        db
          .collection("users")
          .where("accountNumber", "==", parsedAccountNumber)
          .get(),

        db
          .collection("users")
          .where("accountNumber", "==", accountNumber.trim())
          .get(),
      ]);

      const hasDuplicate = [
        ...numericDuplicates.docs,
        ...stringDuplicates.docs,
      ].some((doc) => doc.id !== uid.trim());

      if (hasDuplicate) {
        return res.status(409).json({
          success: false,
          message: "This account number is already assigned to another user.",
        });
      }
    }

    const updates = {
      fullName: fullName.trim(),
      phone: phone.trim(),
    };

    if (accountNumber !== undefined) {
      updates.accountNumber = Number(accountNumber.trim());
    }

    await userRef.update(updates);

    return res.status(200).json({
      success: true,
      message: "User profile updated successfully.",
    });
  } catch (error) {
    console.error("Admin updateUserProfile failed:", error.message);

    return res.status(500).json({
      success: false,
      message: "Unable to update user profile.",
    });
  }
});

app.post("/admin/deleteUser", authenticate, async (req, res) => {
  try {
    if (req.authUser?.isAdmin !== true) {
      return res.status(403).json({
        success: false,
        message: "Admin access required.",
      });
    }

    const uid = typeof req.body?.uid === "string" ? req.body.uid.trim() : "";

    if (!uid || uid.includes("/") || uid.length > 128) {
      return res.status(400).json({
        success: false,
        message: "Invalid user ID.",
      });
    }

    if (uid === req.authUser.uid) {
      return res.status(400).json({
        success: false,
        message: "You cannot delete your own admin account.",
      });
    }

    const db = getDb();
    const auth = getAuth();

    // Verify the target Firebase Authentication account.
    let targetAuthUser;

    try {
      targetAuthUser = await auth.getUser(uid);
    } catch (error) {
      if (error.code === "auth/user-not-found") {
        return res.status(404).json({
          success: false,
          message: "User account not found.",
        });
      }
      throw error;
    }

    // Never allow an admin account to be deleted here.
    if (targetAuthUser.customClaims?.admin === true) {
      return res.status(403).json({
        success: false,
        message: "Admin accounts cannot be deleted from User Management.",
      });
    }

    const userRef = db.collection("users").doc(uid);
    const walletRef = db.collection("wallets").doc(uid);

    const [userDoc, walletDoc, businessDoc] = await Promise.all([
      userRef.get(),
      walletRef.get(),
      db.collection("businesses").doc(uid).get(),
    ]);

    if (!userDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "User profile not found.",
      });
    }

    const profile = userDoc.data() || {};

    // Protect Boss accounts and business owners.
    if (businessDoc.exists || profile.role === "boss") {
      return res.status(409).json({
        success: false,
        message:
          "This Boss account has a business relationship. Remove the business relationship before deleting the account.",
      });
    }

    // Protect Staff accounts.
    if (profile.role === "staff" || profile.businessId || profile.ownerId) {
      return res.status(409).json({
        success: false,
        message:
          "This Staff account is still linked to a business. Remove the staff relationship before deleting the account.",
      });
    }

    // Check pending Add Money and Withdraw Money requests.
    const userTransactions = await db
      .collection("transactions")
      .where("userId", "==", uid)
      .get();

    const hasPendingRequest = userTransactions.docs.some((doc) => {
      const data = doc.data();
      const requestType = String(data.requestType || "").toLowerCase();
      const requestStatus = String(
        data.requestStatus || data.status || "",
      ).toLowerCase();

      return (
        ["add_money", "withdraw_money"].includes(requestType) &&
        requestStatus === "pending"
      );
    });

    if (hasPendingRequest) {
      return res.status(409).json({
        success: false,
        message:
          "This user has a pending Add Money or Withdraw Money request. Resolve it before deleting the account.",
      });
    }

    // The personal wallet must exist and have a valid zero balance.
    if (!walletDoc.exists) {
      return res.status(409).json({
        success: false,
        message:
          "The user's personal wallet could not be verified. Account deletion is blocked.",
      });
    }

    const balance = walletDoc.data()?.balance;

    if (typeof balance !== "number" || !Number.isFinite(balance)) {
      return res.status(409).json({
        success: false,
        message:
          "The user's wallet balance is invalid. Account deletion is blocked.",
      });
    }

    if (balance !== 0) {
      return res.status(409).json({
        success: false,
        message:
          "Cannot delete this user because their wallet still has a balance. Please ensure the balance is zero first.",
      });
    }

    // All safety checks passed. Delete the Firebase Auth account,
    // then remove only the user's profile and personal wallet.
    await auth.deleteUser(uid);

    const batch = db.batch();
    batch.delete(userRef);
    batch.delete(walletRef);
    await batch.commit();

    return res.status(200).json({
      success: true,
      message:
        "User account, personal wallet, and profile deleted successfully.",
    });
  } catch (error) {
    console.error("Admin deleteUser failed:", error.message);

    return res.status(500).json({
      success: false,
      message:
        "Unable to complete user deletion. Please check the account before trying again.",
    });
  }
});

app.post("/admin/setUserDisabled", authenticate, async (req, res) => {
  let uid = "";
  let disabled = false;
  let auth;
  let userRef;
  let walletRef;
  let previousAuthDisabled;
  let previousAccountDisabled;
  let previousWalletDisabled;
  let previousDisabledAt;
  let previousDisabledBy;
  let authChanged = false;
  let firestoreChanged = false;

  try {
    if (req.authUser?.isAdmin !== true) {
      return res.status(403).json({
        success: false,
        message: "Admin access required.",
      });
    }

    uid = typeof req.body?.uid === "string" ? req.body.uid.trim() : "";
    disabled = req.body?.disabled;

    if (
      !uid ||
      uid.includes("/") ||
      uid.length > 128 ||
      typeof disabled !== "boolean"
    ) {
      return res.status(400).json({
        success: false,
        message: "Invalid account status request.",
      });
    }

    if (uid === req.authUser.uid) {
      return res.status(400).json({
        success: false,
        message: "You cannot disable your own admin account.",
      });
    }

    auth = getAuth();
    const db = getDb();

    const [targetAuthUser, userDoc, walletDoc, businessDoc] = await Promise.all(
      [
        auth.getUser(uid).catch((error) => {
          if (error.code === "auth/user-not-found") return null;
          throw error;
        }),
        db.collection("users").doc(uid).get(),
        db.collection("wallets").doc(uid).get(),
        db.collection("businesses").doc(uid).get(),
      ],
    );

    if (!targetAuthUser || !userDoc.exists || !walletDoc.exists) {
      return res.status(404).json({
        success: false,
        message: "User account, profile, or wallet not found.",
      });
    }

    if (targetAuthUser.customClaims?.admin === true) {
      return res.status(403).json({
        success: false,
        message: "Admin accounts cannot be disabled from User Management.",
      });
    }

    const profile = userDoc.data();

    if (
      businessDoc.exists ||
      profile.role === "boss" ||
      profile.role === "staff" ||
      profile.businessId ||
      profile.ownerId
    ) {
      return res.status(403).json({
        success: false,
        message: "Only normal user accounts can be disabled or enabled.",
      });
    }

    userRef = db.collection("users").doc(uid);
    walletRef = db.collection("wallets").doc(uid);

    previousAuthDisabled = targetAuthUser.disabled;
    previousAccountDisabled = userDoc.data().accountDisabled === true;
    previousWalletDisabled = walletDoc.data().isDisabled === true;
    previousDisabledAt = userDoc.data().disabledAt ?? null;
    previousDisabledBy = userDoc.data().disabledBy ?? null;
    // Prevent overriding an account disabled for another reason.
    if (disabled && previousAuthDisabled) {
      return res.status(409).json({
        success: false,
        message: "This account is already disabled in Firebase Authentication.",
      });
    }

    if (disabled && previousWalletDisabled) {
      return res.status(409).json({
        success: false,
        message: "This wallet is already disabled.",
      });
    }

    // Only the original admin can enable an account.
    if (!disabled && previousAccountDisabled !== true) {
      return res.status(409).json({
        success: false,
        message: "This account was not disabled through User Management.",
      });
    }

    if (!disabled && previousDisabledBy !== req.authUser.uid) {
      return res.status(403).json({
        success: false,
        message: "Only the admin who disabled this account can enable it.",
      });
    }

    if (disabled && previousAccountDisabled) {
      return res.status(409).json({
        success: false,
        message: "This account is already disabled through User Management.",
      });
    }

    // Verify all disabled states are consistent before enabling.
    if (!disabled && (!previousAuthDisabled || !previousWalletDisabled)) {
      return res.status(409).json({
        success: false,
        message: "Account status is inconsistent. Please check this account.",
      });
    }

    if (disabled) {
      // Disable Firestore wallet access first.
      const batch = db.batch();

      batch.set(
        userRef,
        {
          accountDisabled: true,
          disabledAt: new Date(),
          disabledBy: req.authUser.uid,
        },
        { merge: true },
      );

      batch.set(
        walletRef,
        {
          isDisabled: true,
        },
        { merge: true },
      );

      await batch.commit();
      firestoreChanged = true;

      // Then disable Firebase Authentication.
      await auth.updateUser(uid, { disabled: true });
      authChanged = true;
    } else {
      // Enable Authentication first, while wallet access stays disabled.
      await auth.updateUser(uid, { disabled: false });
      authChanged = true;

      const batch = db.batch();

      batch.set(
        userRef,
        {
          accountDisabled: false,
          disabledAt: null,
          disabledBy: null,
        },
        { merge: true },
      );

      batch.set(
        walletRef,
        {
          isDisabled: false,
        },
        { merge: true },
      );

      await batch.commit();
      firestoreChanged = true;
    }

    return res.status(200).json({
      success: true,
      disabled,
      message: disabled
        ? "User account disabled successfully."
        : "User account enabled successfully.",
    });
  } catch (error) {
    console.error("Admin setUserDisabled failed:", error.message);

    // Attempt to restore the original state if an operation failed.
    try {
      if (authChanged && auth) {
        await auth.updateUser(uid, {
          disabled: previousAuthDisabled,
        });
      }

      if (firestoreChanged && userRef && walletRef) {
        const db = getDb();
        const rollbackBatch = db.batch();

        rollbackBatch.set(
          userRef,
          {
            accountDisabled: previousAccountDisabled,
            disabledAt: previousDisabledAt,
            disabledBy: previousDisabledBy,
          },
          { merge: true },
        );

        rollbackBatch.set(
          walletRef,
          {
            isDisabled: previousWalletDisabled,
          },
          { merge: true },
        );

        await rollbackBatch.commit();
      }
    } catch (rollbackError) {
      console.error("Account status rollback failed:", rollbackError.message);
    }

    return res.status(500).json({
      success: false,
      message:
        "Unable to update the account status. Please check the account before trying again.",
    });
  }
});

app.listen(PORT, "0.0.0.0", () => {
  console.log(`Boss Access API listening on port ${PORT}`);
});
