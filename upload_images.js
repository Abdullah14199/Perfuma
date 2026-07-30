// Uploads local bottle photos to Firebase Storage and updates Firestore imageUrl
// Usage: node upload_images.js
// Requires: npm install firebase-admin (already installed)
// Place black_afghani.jpg, black_lixuis.jpg, myself.jpg next to this file

const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const { getStorage } = require('firebase-admin/storage');
const fs = require('fs');
const path = require('path');
const serviceAccount = require('./service-account.json');

initializeApp({
  credential: cert(serviceAccount),
  storageBucket: `${serviceAccount.project_id}.appspot.com`,
});

const db = getFirestore();
const bucket = getStorage().bucket();

const uploads = [
  { file: 'black_afghani.jpg', productName: 'Black Afghani' },
  { file: 'black_lixuis.jpg',  productName: 'Black Lixuis'  },
  { file: 'myself.jpg',        productName: 'Myself'        },
];

async function uploadAndUpdate({ file, productName }) {
  const filePath = path.join(__dirname, file);
  if (!fs.existsSync(filePath)) {
    console.warn(`⚠ Skipping "${productName}" — file not found: ${file}`);
    return;
  }

  // Upload to Firebase Storage
  const destination = `products/${file}`;
  await bucket.upload(filePath, {
    destination,
    metadata: { contentType: 'image/jpeg' },
  });

  // Make it publicly readable
  const fileRef = bucket.file(destination);
  await fileRef.makePublic();
  const publicUrl = `https://storage.googleapis.com/${bucket.name}/${destination}`;

  // Find all Firestore products with this name and update imageUrl
  const snapshot = await db
    .collection('products')
    .where('name', '==', productName)
    .get();

  if (snapshot.empty) {
    console.warn(`⚠ No Firestore products found with name "${productName}"`);
    return;
  }

  const batch = db.batch();
  snapshot.docs.forEach((doc) => batch.update(doc.ref, { imageUrl: publicUrl }));
  await batch.commit();

  console.log(`✓ ${productName} — uploaded & updated (${snapshot.size} docs)`);
}

async function run() {
  for (const item of uploads) {
    await uploadAndUpdate(item);
  }
  console.log('Done.');
  process.exit(0);
}

run().catch((err) => {
  console.error(err);
  process.exit(1);
});
