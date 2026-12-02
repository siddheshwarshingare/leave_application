const { initializeApp, cert } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const path = require("path");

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

function getFieldType(value) {
  if (value === null) return "null";
  if (Array.isArray(value)) return "array";
  if (value instanceof Date) return "date";
  if (typeof value === "object") return "object";
  return typeof value;
}

async function main() {
  console.log("READ-ONLY FIRESTORE SCHEMA INSPECTION\n");

  for (const collectionName of collections) {
    console.log(`\n========== ${collectionName} ==========`);

    const snapshot = await db
      .collection(collectionName)
      .limit(5)
      .get();

    console.log(`Sample documents inspected: ${snapshot.size}`);

    if (snapshot.empty) {
      console.log("No documents found in the sample.");
      continue;
    }

    const fieldTypes = {};

    snapshot.docs.forEach((doc) => {
      const data = doc.data();

      for (const [field, value] of Object.entries(data)) {
        const type = getFieldType(value);

        if (!fieldTypes[field]) {
          fieldTypes[field] = new Set();
        }

        fieldTypes[field].add(type);
      }
    });

    console.log("Fields and types from sampled documents:");

    for (const [field, types] of Object.entries(fieldTypes)) {
      console.log(`- ${field}: ${[...types].join(", ")}`);
    }
  }

  console.log("\nInspection complete. No Firestore data was modified.");
}

main().catch((error) => {
  console.error("Inspection failed:", error);
  process.exit(1);
});