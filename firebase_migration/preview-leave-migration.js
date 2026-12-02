const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getAuth } = require("firebase-admin/auth");
const serviceAccount = require("./serviceAccountKey.json");

initializeApp({
  credential: cert(serviceAccount),
});

const db = getFirestore();
const auth = getAuth();
function maskUid(uid) {
  if (!uid || uid.length < 10) return uid;
  return `${uid.substring(0, 5)}...${uid.substring(uid.length - 4)}`;
}

async function getAllUsers() {
  let users = [];
  let nextPageToken;

  do {
    const result = await auth.listUsers(1000, nextPageToken);
    users.push(...result.users);
    nextPageToken = result.pageToken;
  } while (nextPageToken);

  return users;
}

async function previewMigration() {
  console.log("\n========================================");
  console.log("  READ-ONLY LEAVE MIGRATION PREVIEW");
  console.log("========================================\n");

  const users = await getAllUsers();

  const oldUsers = users.filter((u) =>
    u.email &&
    (u.email.toLowerCase().endsWith("@en3.ca") ||
     u.email.toLowerCase().endsWith("@bitts.ca"))
  );

  const newUsers = users.filter((u) =>
    u.email && u.email.toLowerCase().endsWith("@enquad.net")
  );

  // Match accounts by username
  const matches = [];

  for (const oldUser of oldUsers) {
    const oldUsername = oldUser.email.split("@")[0].toLowerCase();

    const matchedNewUsers = newUsers.filter(
      (newUser) => newUser.email.split("@")[0].toLowerCase() === oldUsername
    );

    if (matchedNewUsers.length === 1) {
      matches.push({
        oldUser,
        newUser: matchedNewUsers[0],
      });
    }
  }

  // Read all leave records (NO WRITES)
  const snapshot = await db.collection("leave_requests").get();

  let totalAffected = 0;

  console.log("Matched accounts:", matches.length);
  console.log("Total leave records:", snapshot.size);
  console.log("----------------------------------------\n");

  for (const match of matches) {
    const oldUid = match.oldUser.uid;

    const records = snapshot.docs.filter(
      (doc) => doc.data().uid === oldUid
    );

    if (records.length === 0) continue;

    totalAffected += records.length;

    console.log(`Employee: ${match.oldUser.email}`);
    console.log(`New Account: ${match.newUser.email}`);
    console.log(`Old UID: ${maskUid(match.oldUser.uid)}`);
    console.log(`New UID: ${maskUid(match.newUser.uid)}`);
    console.log(`Leave Records: ${records.length}`);
    console.log("----------------------------------------");
  }

  console.log("\n========== SUMMARY ==========");
  console.log("Matched old/new accounts:", matches.length);
  console.log("Leave records to review:", totalAffected);
  console.log("==========================");

  console.log("\nREAD-ONLY PREVIEW COMPLETE.");
  console.log("Firestore data was NOT modified.\n");
}

previewMigration().catch((error) => {
  console.error("Preview failed:", error);
});