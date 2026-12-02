
const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getAuth } = require("firebase-admin/auth");

const serviceAccount = require("./serviceAccountKey.json");

initializeApp({
  credential: cert(serviceAccount),
});

const db = getFirestore();
const auth = getAuth();

async function main() {
  console.log("\n======================================");
  console.log("  C-OFF MIGRATION PREVIEW (READ ONLY)");
  console.log("======================================\n");

  // Fetch all Auth users
  const allUsers = [];
  let nextPageToken;

  do {
    const result = await auth.listUsers(1000, nextPageToken);
    allUsers.push(...result.users);
    nextPageToken = result.pageToken;
  } while (nextPageToken);

  const oldUsers = allUsers.filter((u) =>
    u.email?.endsWith("@en3.ca") ||
    u.email?.endsWith("@bitts.ca")
  );

  const newUsers = allUsers.filter((u) =>
    u.email?.endsWith("@enquad.net")
  );

  // Match old and new accounts by username
  const mappings = [];

  for (const oldUser of oldUsers) {
    const username = oldUser.email.split("@")[0];

    const matches = newUsers.filter(
      (u) => u.email.split("@")[0] === username
    );

    if (matches.length === 1) {
      mappings.push({
        oldEmail: oldUser.email,
        newEmail: matches[0].email,
        oldUid: oldUser.uid,
        newUid: matches[0].uid,
      });
    }
  }

  console.log("Matched accounts:", mappings.length);

  // Read all C-Off requests
  const snapshot = await db.collection("coff_requests").get();

  console.log("Total C-Off documents:", snapshot.size);
  console.log("--------------------------------------");

  let totalToMigrate = 0;
  let alreadyExists = 0;

  for (const mapping of mappings) {
    const oldRecords = snapshot.docs.filter(
      (doc) => doc.data().uid === mapping.oldUid
    );

    const newRecords = snapshot.docs.filter(
      (doc) => doc.data().uid === mapping.newUid
    );

    let migrateCount = 0;
    let duplicateCount = 0;

    for (const oldDoc of oldRecords) {
      const oldData = oldDoc.data();

      // Existing C-Off document IDs follow UID_workedDate.
      // Check whether the corresponding new UID document already exists.
      const suffix = oldDoc.id.startsWith(mapping.oldUid + "_")
        ? oldDoc.id.substring(mapping.oldUid.length)
        : null;

      const targetDocId = suffix
        ? mapping.newUid + suffix
        : null;

      const existsById = targetDocId
        ? snapshot.docs.some((doc) => doc.id === targetDocId)
        : false;

      if (existsById) {
        duplicateCount++;
      } else {
        migrateCount++;
      }
    }

    totalToMigrate += migrateCount;
    alreadyExists += duplicateCount;

    if (oldRecords.length > 0) {
      console.log(`${mapping.oldEmail} -> ${mapping.newEmail}`);
      console.log(`Old C-Off records: ${oldRecords.length}`);
      console.log(`Already exists on new account: ${duplicateCount}`);
      console.log(`Potentially migrate: ${migrateCount}`);
      console.log("--------------------------------------");
    }
  }

  console.log("\n======================================");
  console.log("  C-OFF PREVIEW SUMMARY");
  console.log("======================================");
  console.log("Matched accounts:", mappings.length);
  console.log("Already existing:", alreadyExists);
  console.log("Potential migration:", totalToMigrate);
  console.log("\nDRY RUN COMPLETE.");
  console.log("No Firestore data was modified.");
}

main().catch((error) => {
  console.error("Preview failed:", error);
});
