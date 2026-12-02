const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getAuth } = require("firebase-admin/auth");

const serviceAccount = require("./serviceAccountKey.json");

initializeApp({
  credential: cert(serviceAccount),
});

const db = getFirestore();
const auth = getAuth();
const EXPECTED_MATCHES = 17;
const EXPECTED_RECORDS = 98;

const APPLY_MODE = process.argv.includes("--apply");

function normalizeEmail(email) {
  return (email || "").trim().toLowerCase();
}

function maskUid(uid) {
  if (uid.length < 10) return uid;
  return `${uid.slice(0, 5)}...${uid.slice(-4)}`;
}

async function getAllUsers() {
  const users = [];
  let nextPageToken;

  do {
    const result = await auth.listUsers(1000, nextPageToken);
    users.push(...result.users);
    nextPageToken = result.pageToken;
  } while (nextPageToken);

  return users;
}

async function main() {
  console.log("\n======================================");
  console.log(APPLY_MODE ? "  MIGRATION APPLY MODE" : "  MIGRATION DRY RUN");
  console.log("======================================\n");

  // Read Firebase Auth users
  const users = await getAllUsers();

  const oldUsers = users.filter((user) => {
    const email = normalizeEmail(user.email);
    return email.endsWith("@en3.ca") || email.endsWith("@bitts.ca");
  });

  const newUsers = users.filter((user) =>
    normalizeEmail(user.email).endsWith("@enquad.net")
  );

  // Match old and new accounts by username
  const mappings = [];

  for (const oldUser of oldUsers) {
    const oldUsername = normalizeEmail(oldUser.email).split("@")[0];

    const candidates = newUsers.filter(
      (newUser) =>
        normalizeEmail(newUser.email).split("@")[0] === oldUsername
    );

    if (candidates.length === 1) {
      mappings.push({
        oldUser,
        newUser: candidates[0],
      });
    }
  }

  if (mappings.length !== EXPECTED_MATCHES) {
    throw new Error(
      `Safety check failed: expected ${EXPECTED_MATCHES} matches, found ${mappings.length}. Aborting.`
    );
  }

  // Read old leave records and prepare update list
  const updates = [];

  for (const mapping of mappings) {
    const snapshot = await db
      .collection("leave_requests")
      .where("uid", "==", mapping.oldUser.uid)
      .get();

    for (const doc of snapshot.docs) {
      updates.push({
        doc,
        oldUid: mapping.oldUser.uid,
        newUid: mapping.newUser.uid,
        oldEmail: mapping.oldUser.email,
        newEmail: mapping.newUser.email,
      });
    }
  }

  // Preview
  console.log("Matched accounts:", mappings.length);
  console.log("Records found:", updates.length);
  console.log("--------------------------------------\n");

  for (const mapping of mappings) {
    const count = updates.filter(
      (item) => item.oldUid === mapping.oldUser.uid
    ).length;

    if (count === 0) continue;

    console.log(`${mapping.oldUser.email} -> ${mapping.newUser.email}`);
    console.log(`Old UID: ${maskUid(mapping.oldUser.uid)}`);
    console.log(`New UID: ${maskUid(mapping.newUser.uid)}`);
    console.log(`Records: ${count}`);
    console.log("--------------------------------------");
  }

  // Safety checks
  if (updates.length !== EXPECTED_RECORDS) {
    throw new Error(
      `Safety check failed: expected ${EXPECTED_RECORDS} records, found ${updates.length}. No changes made.`
    );
  }

  console.log("\nTotal records:", updates.length);

  // Default mode is READ ONLY
  if (!APPLY_MODE) {
    console.log("\nDRY RUN COMPLETE.");
    console.log("No Firestore data was modified.");
    console.log("\nTo apply, run:");
    console.log("node migrate-leave-history.js --apply\n");
    return;
  }

  // Explicit confirmation required
  const readline = require("readline");

  const rl = readline.createInterface({
    input: process.stdin,
    output: process.stdout,
  });

  const answer = await new Promise((resolve) => {
    rl.question(
      `\nType MIGRATE ${EXPECTED_RECORDS} to confirm: `,
      resolve
    );
  });

  rl.close();

  if (answer.trim() !== `MIGRATE ${EXPECTED_RECORDS}`) {
    console.log("\nConfirmation incorrect. No changes made.");
    return;
  }

  // Apply UID-only updates in batches
  let batch = db.batch();
  let batchCount = 0;
  let totalUpdated = 0;

  for (const item of updates) {
    batch.update(item.doc.ref, {
      uid: item.newUid,
    });

    batchCount++;
    totalUpdated++;

    if (batchCount === 400) {
      await batch.commit();
      batch = db.batch();
      batchCount = 0;
    }
  }

  if (batchCount > 0) {
    await batch.commit();
  }

  console.log("\n======================================");
  console.log("MIGRATION COMPLETED");
  console.log("Records updated:", totalUpdated);
  console.log("======================================");
  console.log("Only the uid field was updated.");
  console.log("No documents were deleted.");
  console.log("No other fields were modified.\n");
}

main().catch((error) => {
  console.error("\nERROR:", error.message);
  process.exit(1);
});
