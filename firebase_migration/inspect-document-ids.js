const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");

const serviceAccount = require("./serviceAccountKey.json");

initializeApp({
  credential: cert(serviceAccount),
});

const db = getFirestore();

const collections = [
  "users",
  "leave_requests",
  "toatl_leave",
  "notifications",
  "coff_requests",
];

async function main() {
  console.log("READ-ONLY DOCUMENT ID INSPECTION\n");

  for (const collectionName of collections) {
    console.log(`\n========== ${collectionName} ==========`);

    const snapshot = await db.collection(collectionName).limit(5).get();

    if (snapshot.empty) {
      console.log("Collection is empty.");
      continue;
    }

    snapshot.docs.forEach((doc) => {
      const data = doc.data();

      console.log({
        documentId: doc.id,
        uid: data.uid ?? null,
        email: data.email ?? data.employeeEmail ?? null,
        emp_code: data.emp_code ?? null,
      });
    });
  }

  console.log("\nInspection complete. No data was modified.");
}

main().catch((error) => {
  console.error("Inspection failed:", error);
  process.exit(1);
});