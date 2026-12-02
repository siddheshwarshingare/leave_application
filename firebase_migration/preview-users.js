const fs = require("fs");
const path = require("path");

const { initializeApp, cert } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");

const serviceAccountPath = path.join(__dirname, "serviceAccountKey.json");

if (!fs.existsSync(serviceAccountPath)) {
  console.error("ERROR: serviceAccountKey.json not found.");
  process.exit(1);
}

const serviceAccount = require(serviceAccountPath);

initializeApp({
  credential: cert(serviceAccount),
});

const auth = getAuth();

const OLD_DOMAINS = ["en3.ca", "bitts.ca"];
const NEW_DOMAIN = "enquad.net";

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

function getEmailParts(user) {
  if (!user.email) return null;

  const parts = user.email.toLowerCase().split("@");

  if (parts.length !== 2) return null;

  return {
    username: parts[0],
    domain: parts[1],
  };
}

async function main() {
  console.log("Fetching Firebase Authentication users...\n");

  const users = await getAllUsers();

  const oldUsers = users.filter((user) => {
    const parts = getEmailParts(user);
    return parts && OLD_DOMAINS.includes(parts.domain);
  });

  const newUsers = users.filter((user) => {
    const parts = getEmailParts(user);
    return parts && parts.domain === NEW_DOMAIN;
  });

  const matches = [];
  const unmatchedNew = [];
  const ambiguous = [];

  for (const newUser of newUsers) {
    const newParts = getEmailParts(newUser);

    const oldMatches = oldUsers.filter((oldUser) => {
      const oldParts = getEmailParts(oldUser);

      return oldParts && oldParts.username === newParts.username;
    });

    if (oldMatches.length === 1) {
      matches.push({
        oldEmail: oldMatches[0].email,
        oldUid: oldMatches[0].uid,
        newEmail: newUser.email,
        newUid: newUser.uid,
      });
    } else if (oldMatches.length === 0) {
      unmatchedNew.push({
        newEmail: newUser.email,
        newUid: newUser.uid,
      });
    } else {
      ambiguous.push({
        newEmail: newUser.email,
        newUid: newUser.uid,
        oldMatches: oldMatches.map((user) => ({
          email: user.email,
          uid: user.uid,
        })),
      });
    }
  }

  console.log("========== MIGRATION PREVIEW ==========\n");

  console.log(`Total Firebase Auth users: ${users.length}`);
  console.log(`Old accounts: ${oldUsers.length}`);
  console.log(`New Enquad accounts: ${newUsers.length}`);
  console.log(`Matched pairs: ${matches.length}`);
  console.log(`Unmatched new accounts: ${unmatchedNew.length}`);
  console.log(`Ambiguous matches: ${ambiguous.length}`);

  console.log("\n========== MATCHED ACCOUNTS ==========");

  matches.forEach((match, index) => {
    console.log(`\n${index + 1}.`);
    console.log(`OLD: ${match.oldEmail}`);
    console.log(`OLD UID: ${match.oldUid}`);
    console.log(`NEW: ${match.newEmail}`);
    console.log(`NEW UID: ${match.newUid}`);
  });

  console.log("\n========== UNMATCHED NEW ACCOUNTS ==========");

  unmatchedNew.forEach((user) => {
    console.log(`${user.newEmail} | ${user.newUid}`);
  });

  console.log("\n========== AMBIGUOUS MATCHES ==========");

  ambiguous.forEach((entry) => {
    console.log(`\nNew account: ${entry.newEmail}`);

    entry.oldMatches.forEach((oldUser) => {
      console.log(`  Old account: ${oldUser.email} | ${oldUser.uid}`);
    });
  });

  const report = {
    generatedAt: new Date().toISOString(),
    mode: "READ_ONLY_AUTH_PREVIEW",
    counts: {
      totalUsers: users.length,
      oldUsers: oldUsers.length,
      newUsers: newUsers.length,
      matched: matches.length,
      unmatched: unmatchedNew.length,
      ambiguous: ambiguous.length,
    },
    matches,
    unmatchedNew,
    ambiguous,
  };

  const reportPath = path.join(__dirname, "migration-report.json");

  fs.writeFileSync(reportPath, JSON.stringify(report, null, 2));

  console.log("\nReport saved to migration-report.json");
  console.log("\nPreview completed. No Firebase data was modified.");
}

main().catch((error) => {
  console.error("\nMigration preview failed:");
  console.error(error);
  process.exit(1);
});