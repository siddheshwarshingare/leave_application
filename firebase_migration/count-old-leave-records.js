const { initializeApp, cert } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");
const { getFirestore } = require("firebase-admin/firestore");

const serviceAccount = require("./serviceAccountKey.json");

initializeApp({
  credential: cert(serviceAccount),
});

const auth = getAuth();
const db = getFirestore();

async function getAllUsers() {
  const users = [];
  let pageToken;

  do {
    const result = await auth.listUsers(1000, pageToken);
    users.push(...result.users);
    pageToken = result.pageToken;
  } while (pageToken);

  return users;
}

async function main() {
  console.log("READ-ONLY LEAVE RECORD COUNT\n");

  const authUsers = await getAllUsers();

  const oldUsers = authUsers.filter((u) =>
    ["en3.ca", "bitts.ca"].some((domain =>
      u.email?.toLowerCase().endsWith(`@${domain}`)
    ))
  );

  const newUsers = authUsers.filter((u) =>
    u.email?.toLowerCase().endsWith("@enquad.net")
  );

  // Match using email username
  const newUserMap = new Map();

  for (const user of newUsers) {
    const username = user.email.split("@")[0].toLowerCase();

    if (!newUserMap.has(username)) {
      newUserMap.set(username, []);
    }

    newUserMap.get(username).push(user);
  }

  const matchedOldUsers = oldUsers.filter((oldUser) => {
    const username = oldUser.email.split("@")[0].toLowerCase();
    return newUserMap.get(username)?.length === 1;
  });

  const oldUidToEmail = new Map(
    matchedOldUsers.map((u) => [u.uid, u.email])
  );

  const snapshot = await db.collection("leave_requests").get();

  const counts = {};

  for (const doc of snapshot.docs) {
    const data = doc.data();

    if (!oldUidToEmail.has(data.uid)) continue;

    const email = oldUidToEmail.get(data.uid);

    counts[email] = (counts[email] || 0) + 1;
  }

  console.log("Matched old accounts:", matchedOldUsers.length);
  console.log("Total leave request documents:", snapshot.size);
  console.log("\nOld accounts with leave records:");

  for (const [email, count] of Object.entries(counts)) {
    console.log(`${email}: ${count} records`);
  }

  console.log("\nTotal leave records belonging to matched old accounts:",
    Object.values(counts).reduce((sum, count) => sum + count, 0)
  );

  console.log("\nInspection complete. No Firestore data was modified.");
}

main().catch((error) => {
  console.error("Inspection failed:", error);
  process.exit(1);
});