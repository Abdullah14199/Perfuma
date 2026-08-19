// Renames existing catalog products to new house names (keeps brand, notes,
// price, and doc IDs untouched — only the `name` field changes), and adds
// the new "Velara" product (YSL Libre-inspired).
//
// Safe to re-run: renames are no-ops once applied (old name no longer
// matches), and Velara is deleted before being re-added.
//
// Run with: node rename_and_add_products.js
// Requires: npm install firebase-admin
// Uses the same service-account.json as the other seed/update scripts.

const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const serviceAccount = require('./service-account.json');

initializeApp({ credential: cert(serviceAccount) });

const db = getFirestore();

// oldName → { newName, inspiredBy: "Original Name by Brand" }
// The inspiration credit is appended to each product's existing description.
const renameMap = {
  'Black Opium': { newName: 'Noctura', inspiredBy: 'Black Opium by Yves Saint Laurent' },
  'Invictus': { newName: 'Aquora', inspiredBy: 'Invictus by Paco Rabanne' },
  'خمرة (Khamra)': { newName: 'Kahraman', inspiredBy: 'Khamra by Lattafa Perfumes' },
  'Scandal': { newName: 'Audace', inspiredBy: 'Scandal by Jean Paul Gaultier' },
  'Silver Scent': { newName: 'Argenta', inspiredBy: 'Silver Scent by Jacques Bogart' },
  'Layton': { newName: 'Elyon', inspiredBy: 'Layton by Parfums de Marly' },
  'Love is Heavenly': { newName: 'Seraphine', inspiredBy: "Love is Heavenly by Victoria's Secret" },
  'Gucci Flora': { newName: 'Florinda', inspiredBy: 'Flora by Gucci' },
  'Yara': { newName: 'Yasmara', inspiredBy: 'Yara by Lattafa Perfumes' },
  'MYSLF': { newName: 'Ipsara', inspiredBy: 'MYSLF by Yves Saint Laurent' },
  'Kayali Vanilla 28': { newName: 'Vanoire', inspiredBy: 'Vanilla 28 by Kayali Fragrances' },
  'Jaguar Classic': { newName: 'Savanne', inspiredBy: 'Jaguar Classic by Jaguar' },
  'Good Girl': { newName: 'Rebelle', inspiredBy: 'Good Girl by Carolina Herrera' },
  'Oud Bouquet': { newName: 'Oudessa', inspiredBy: 'Oud Bouquet by Arabian Oud' },
  'Sauvage': { newName: 'Ferox', inspiredBy: 'Sauvage by Dior' },
  'Black Afghano': { newName: 'Umbra', inspiredBy: 'Black Afgano by Nasomatto' },
  "J'adore": { newName: 'Eloria', inspiredBy: "J'adore by Dior" },
  'Stronger With You': { newName: 'Vaillant', inspiredBy: 'Stronger With You by Emporio Armani' },
  'Alexandria II': { newName: 'Alexandrite', inspiredBy: 'Alexandria II by Xerjoff' },
  "Black L'Exces": { newName: 'Exalt', inspiredBy: "Black L'Exces by Paco Rabanne" },
  'Bakarat Rouge': { newName: 'Carmine', inspiredBy: 'Baccarat Rouge 540 by Maison Francis Kurkdjian' },
};

async function renameProducts() {
  let renamed = 0;
  for (const [oldName, { newName, inspiredBy }] of Object.entries(renameMap)) {
    const snapshot = await db
      .collection('products')
      .where('name', '==', oldName)
      .get();
    if (snapshot.empty) continue;
    const batch = db.batch();
    const creditLine = ` Inspired by ${inspiredBy}.`;
    snapshot.docs.forEach((doc) => {
      const currentDesc = doc.data().description || '';
      const newDesc = currentDesc.includes('Inspired by')
        ? currentDesc
        : currentDesc.trim() + creditLine;
      batch.update(doc.ref, { name: newName, description: newDesc });
    });
    await batch.commit();
    renamed += snapshot.size;
    console.log(`  ${oldName} → ${newName} (${snapshot.size} docs)`);
  }
  console.log(`✓ Renamed ${renamed} product documents`);
}

async function addVelara() {
  // Delete-first so re-running this script doesn't create duplicates.
  const existing = await db
    .collection('products')
    .where('name', '==', 'Velara')
    .get();
  if (!existing.empty) {
    const delBatch = db.batch();
    existing.docs.forEach((doc) => delBatch.delete(doc.ref));
    await delBatch.commit();
    console.log(`✓ Deleted ${existing.size} existing "Velara" docs`);
  }

  const volumes = [
    { volume: '50ml', price: 500.0 },
    { volume: '100ml', price: 850.0 },
  ];

  const batch = db.batch();
  for (const v of volumes) {
    const ref = db.collection('products').doc();
    batch.set(ref, {
      name: 'Velara',
      brand: 'Yves Saint Laurent',
      category: 'Floral',
      gender: 'Women',
      season: 'Spring',
      strength: 'Strong',
      bestTime: 'Anytime',
      longevity: '6-9',
      topNotes: ['Lavender', 'Mandarin Orange', 'Blackcurrant'],
      middleNotes: ['Jasmine Sambac', 'Orange Blossom'],
      baseNotes: ['Madagascar Vanilla', 'Musk', 'Ambergris', 'Cedar'],
      description:
        'A floral fragrance of freedom. Lavender and blackcurrant open into a heart of jasmine sambac and orange blossom, settling into a warm base of Madagascar vanilla, musk, and ambergris — bold, radiant, and unapologetically free. Inspired by Libre by Yves Saint Laurent.',
      imageUrl: 'https://www.faces.eg/dw/image/v2/BJSM_PRD/on/demandware.static/-/Sites-faces-master-catalog/default/dw345379dd/product/3614272648425_main/3614272648425_main.jpg?sw=800&sh=800',
      price: v.price,
      volume: v.volume,
      inStock: true,
      rating: 0.0,
      reviewCount: 0,
    });
  }
  await batch.commit();
  console.log('✓ Added 2 "Velara" product documents (50ml + 100ml)');
}

async function run() {
  await renameProducts();
  await addVelara();
  process.exit(0);
}

run().catch((err) => {
  console.error('Failed:', err);
  process.exit(1);
});
