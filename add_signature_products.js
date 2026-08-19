// Adds the "Our Signature" line — 3 exclusive in-house blends — to Firestore.
// Each blend is inspired by mixing two existing perfumes in the catalog:
//   Blossom = Black Opium + La Vie Est Belle
//   Lavora  = Black L'Exces + Bakarat Rouge
//   Saffrox = Bakarat Rouge + Sauvage
//
// Run with: node add_signature_products.js
// Requires: npm install firebase-admin
// Uses the same service-account.json as seed_products.js / update_product_details.js

const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const serviceAccount = require('./service-account.json');

initializeApp({ credential: cert(serviceAccount) });

const db = getFirestore();

// Placeholder network images (no dedicated product photo yet)
const pimg = (seed) => `https://picsum.photos/seed/${seed}/375/500`;

const CATEGORY = 'Our Signature';
const BRAND = 'Perfuma Signature';

const signatureBlends = [
  {
    name: 'Blossom',
    gender: 'Women',
    season: 'All Seasons',
    strength: 'Strong',
    bestTime: 'Anytime',
    longevity: '7-9',
    imageUrl: pimg('perfuma-blossom'),
    description:
      'An exclusive Perfuma creation marrying the seductive dark allure of oriental gourmand with soft floral radiance. Blackcurrant and pear open into a heart of iris and jasmine, warmed by praline, vanilla, and patchouli — bold yet blooming, unmistakably Blossom. Inspired by the union of two icons.',
    topNotes: ['Pink Pepper', 'Blackcurrant', 'Pear'],
    middleNotes: ['Iris', 'Jasmine', 'Orange Blossom'],
    baseNotes: ['Praline', 'Vanilla', 'Patchouli', 'Tonka Bean'],
  },
  {
    name: 'Lavora',
    gender: 'Unisex',
    season: 'Winter',
    strength: 'Strong',
    bestTime: 'Party',
    longevity: '8-11',
    imageUrl: pimg('perfuma-lavora'),
    description:
      'A daring signature blend of smoky oud and warm amber. Saffron and jasmine ignite over a heart of oud, amberwood, and incense, grounded in musk, cedar, and fir resin — mysterious, opulent, and entirely our own. A statement scent for those who leave a lasting impression.',
    topNotes: ['Saffron', 'Spices', 'Jasmine'],
    middleNotes: ['Oud', 'Amberwood', 'Incense'],
    baseNotes: ['Musk', 'Cedar', 'Sandalwood', 'Fir Resin'],
  },
  {
    name: 'Saffrox',
    gender: 'Men',
    season: 'Autumn',
    strength: 'Strong',
    bestTime: 'Anytime',
    longevity: '7-10',
    imageUrl: pimg('perfuma-saffrox'),
    description:
      'Where spice meets freshness. Saffron, bergamot, and pepper open into a heart of amberwood, Sichuan pepper, and lavender, settling into ambroxan, cedar, and fir resin — a modern signature scent for the bold and the free. A Perfuma original born from two icons of the oriental-fresh world.',
    topNotes: ['Saffron', 'Bergamot', 'Pepper'],
    middleNotes: ['Amberwood', 'Sichuan Pepper', 'Lavender'],
    baseNotes: ['Ambroxan', 'Cedar', 'Fir Resin'],
  },
];

const volumes = [
  { volume: '50ml', price: 500.0 },
  { volume: '100ml', price: 850.0 },
];

async function deleteExistingSignatureProducts() {
  const snapshot = await db
    .collection('products')
    .where('category', '==', CATEGORY)
    .get();
  if (snapshot.empty) return;
  const batch = db.batch();
  snapshot.docs.forEach((doc) => batch.delete(doc.ref));
  await batch.commit();
  console.log(`✓ Deleted ${snapshot.size} existing "${CATEGORY}" products`);
}

async function run() {
  await deleteExistingSignatureProducts();

  const batch = db.batch();
  let count = 0;

  for (const blend of signatureBlends) {
    for (const v of volumes) {
      const ref = db.collection('products').doc();
      batch.set(ref, {
        name: blend.name,
        brand: BRAND,
        category: CATEGORY,
        gender: blend.gender,
        season: blend.season,
        strength: blend.strength,
        bestTime: blend.bestTime,
        longevity: blend.longevity,
        topNotes: blend.topNotes,
        middleNotes: blend.middleNotes,
        baseNotes: blend.baseNotes,
        description: blend.description,
        imageUrl: blend.imageUrl,
        price: v.price,
        volume: v.volume,
        inStock: true,
        rating: 0.0,
        reviewCount: 0,
      });
      count++;
    }
  }

  await batch.commit();
  console.log(`✓ Added ${count} product documents (${signatureBlends.length} signature blends × 2 volumes)`);
  process.exit(0);
}

run().catch((err) => {
  console.error('Failed to add signature products:', err);
  process.exit(1);
});
