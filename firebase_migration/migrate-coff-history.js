
const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getAuth } = require("firebase-admin/auth");
const readline = require("readline");

const serviceAccount = require("./serviceAccountKey.json");

initializeApp({
  credential: cert(serviceAccount),
});

const db = getFirestore();
const auth = getAuth();

const EXPECTED_MATCHES = 17;
const EXPECTED_RECORDS = 16;

async function main() {
  const applyMode = process.argv.includes("--apply");

  console.log("\n======================================");
  console.log(applyMode ? "  C-OFF MIGRATION APPLY MODE" : "  C-OFF MIGRATION DRY RUN");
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

  if (mappings.length !== EXPECTED_MATCHES) {
    throw new Error(
      `Expected ${EXPECTED_MATCHES} mappings, found ${mappings.length}. Aborting.`
    );
  }

  // Read C-Off documents
  const snapshot = await db.collection("coff_requests").get();

  console.log("Total C-Off documents:", snapshot.size);
  console.log("--------------------------------------");

  const migrationDocs = [];
  const targetIds = new Set(snapshot.docs.map((doc) => doc.id));

  for (const mapping of mappings) {
    const oldRecords = snapshot.docs.filter(
      (doc) => doc.data().uid === mapping.oldUid
    );

    let skipped = 0;
    const eligible = [];

    for (const oldDoc of oldRecords) {
      // Check if a corresponding new UID document already exists
      const suffix = oldDoc.id.startsWith(mapping.oldUid + "_")
        ? oldDoc.id.substring(mapping.oldUid.length)
        : null;

      const targetDocId = suffix
        ? mapping.newUid + suffix
        : null;

      if (targetDocId && targetIds.has(targetDocId)) {
        skipped++;
        continue;
      }

      eligible.push({
        docId: oldDoc.id,
        oldUid: mapping.oldUid,
        newUid: mapping.newUid,
        oldEmail: mapping.oldEmail,
        newEmail: mapping.newEmail,
      });
    }

    if (oldRecords.length > 0) {
      console.log(`${mapping.oldEmail} -> ${mapping.newEmail}`);
      console.log(`Old C-Off records: ${oldRecords.length}`);
      console.log(`Already exists: ${skipped}`);
      console.log(`Eligible to migrate: ${eligible.length}`);
      console.log("--------------------------------------");
    }

    migrationDocs.push(...eligible);
  }

  console.log("\n======================================");
  console.log("  MIGRATION SUMMARY");
  console.log("======================================");
  console.log("Matched accounts:", mappings.length);
  console.log("Already existing/skipped:", EXPECTED_RECORDS - migrationDocs.length);
  console.log("Records to migrate:", migrationDocs.length);

  // Guard against unexpected changes
  if (migrationDocs.length !== EXPECTED_RECORDS) {
    throw new Error(
      `Expected ${EXPECTED_RECORDS} records, found ${migrationDocs.length}. Aborting.`
    );
  }

  if (!applyMode) {
    console.log("\nDRY RUN COMPLETE.");
    console.log("No Firestore data was modified.");
    console.log("\nTo apply, run:");
    console.log("node migrate-coff-history.js --apply");
    return;
  }

  // Explicit confirmation required
  const rl = readline.createInterface({
    input: process.stdin,
    output: process.stdout,
  });

  const answer = await new Promise((resolve) => {
    rl.question("\nType MIGRATE 16 to confirm: ", resolve);
  });

  rl.close();

  if (answer.trim() !== "MIGRATE 16") {
    console.log("\nConfirmation did not match. Migration cancelled.");
    return;
  }

  // Update ONLY the uid field
  for (let i = 0; i < migrationDocs.length; i += 400) {
    const chunk = migrationDocs.slice(i, i + 400);
    const batch = db.batch();

    for (const record of chunk) {
      batch.update(
        db.collection("coff_requests").doc(record.docId),
        { uid: record.newUid }
      );
    }

    await batch.commit();
  }

  console.log("\n======================================");
  console.log("  MIGRATION COMPLETED");
  console.log("======================================");
  console.log("Records updated:", migrationDocs.length);
  console.log("Only the uid field was updated.");
  console.log("No documents were deleted.");
  console.log("No other fields were modified.");
}

main().catch((error) => {
  console.error("\nMigration failed:", error.message);
});
