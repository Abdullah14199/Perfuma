// Updates existing Firestore products with real fragrance data:
// longevity (hours range), strength, bestTime, and top/middle/base notes.
// Values are based on Fragrantica community longevity/sillage vote consensus.
// NOTE: this was already run successfully — the data is live in Firestore.
//
// Run with: node update_product_details.js
// Requires: npm install firebase-admin
// Place your Firebase service account JSON next to this file as service-account.json

const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const serviceAccount = require('./service-account.json');

initializeApp({ credential: cert(serviceAccount) });

const db = getFirestore();

// Keyed by exact product name used in seed_products.js
const details = {
  'Noctura': {
    longevity: '7-10',
    strength: 'Strong',
    bestTime: 'Night',
    topNotes: ['Pink Pepper', 'Orange Blossom', 'Pear'],
    middleNotes: ['Coffee', 'Jasmine', 'Bitter Almond', 'Licorice'],
    baseNotes: ['Vanilla', 'Patchouli', 'Cedar', 'Cashmere Wood'],
  },
  'Aquora': {
    longevity: '5-7',
    strength: 'Moderate',
    bestTime: 'Morning',
    topNotes: ['Sea Notes', 'Grapefruit', 'Mandarin Orange'],
    middleNotes: ['Bay Leaf', 'Jasmine'],
    baseNotes: ['Guaiac Wood', 'Ambergris', 'Patchouli', 'Oakmoss'],
  },
  'Kahraman': {
    longevity: '8-12',
    strength: 'Strong',
    bestTime: 'Night',
    topNotes: ['Cinnamon', 'Bergamot', 'Saffron'],
    middleNotes: ['Dates', 'Praline', 'Tuberose'],
    baseNotes: ['Vanilla', 'Tonka Bean', 'Benzoin', 'Amberwood', 'Oud', 'Musk'],
  },
  'Audace': {
    longevity: '6-8',
    strength: 'Moderate',
    bestTime: 'Night',
    topNotes: ['Blood Orange', 'Mandarin Orange'],
    middleNotes: ['Honey', 'Gardenia', 'Orange Blossom', 'Peach'],
    baseNotes: ['Beeswax', 'Patchouli', 'Licorice'],
  },
  'Argenta': {
    longevity: '6-9',
    strength: 'Strong',
    bestTime: 'Night',
    topNotes: ['Orange Blossom', 'Lemon'],
    middleNotes: ['Lavender', 'Cardamom', 'Spices'],
    baseNotes: ['Tonka Bean', 'Teak Wood', 'Vetiver', 'Musk'],
  },
  'Elyon': {
    longevity: '8-12',
    strength: 'Strong',
    bestTime: 'Party',
    topNotes: ['Apple', 'Lavender', 'Bergamot', 'Mandarin Orange'],
    middleNotes: ['Violet', 'Jasmine', 'Geranium'],
    baseNotes: ['Vanilla', 'Cardamom', 'Sandalwood', 'Guaiac Wood', 'Patchouli', 'Pepper'],
  },
  'Seraphine': {
    longevity: '3-5',
    strength: 'Light',
    bestTime: 'Morning',
    topNotes: ['Mandarin Blossom', 'Blackberry'],
    middleNotes: ['Water Lily', 'Peony', 'Orchid'],
    baseNotes: ['Musk', 'Sandalwood'],
  },
  'Florinda': {
    longevity: '5-7',
    strength: 'Moderate',
    bestTime: 'Morning',
    topNotes: ['Citrus', 'Peony'],
    middleNotes: ['Rose', 'Osmanthus'],
    baseNotes: ['Patchouli', 'Sandalwood', 'Musk'],
  },
  'Yasmara': {
    longevity: '6-8',
    strength: 'Moderate',
    bestTime: 'Night',
    topNotes: ['Orchid', 'Heliotrope', 'Tangerine'],
    middleNotes: ['Tropical Fruits', 'Gourmand Accord'],
    baseNotes: ['Vanilla', 'Musk', 'Sandalwood'],
  },
  'Ipsara': {
    longevity: '6-8',
    strength: 'Moderate',
    bestTime: 'Anytime',
    topNotes: ['Calabrian Bergamot'],
    middleNotes: ['Orange Blossom'],
    baseNotes: ['Ambrofix', 'Patchouli', 'Woody Notes'],
  },
  'Vanoire': {
    longevity: '7-10',
    strength: 'Strong',
    bestTime: 'Night',
    topNotes: ['Vanilla Orchid', 'Jasmine'],
    middleNotes: ['Brown Sugar', 'Tonka Bean'],
    baseNotes: ['Amber Woods', 'Patchouli', 'Musk'],
  },
  'Savanne': {
    longevity: '4-6',
    strength: 'Light',
    bestTime: 'Morning',
    topNotes: ['Bergamot', 'Mandarin Orange', 'Lavender'],
    middleNotes: ['Ginger', 'Orange Blossom'],
    baseNotes: ['Sandalwood', 'Benzoin', 'White Musk'],
  },
  'Rebelle': {
    longevity: '7-10',
    strength: 'Strong',
    bestTime: 'Party',
    topNotes: ['Almond', 'Coffee', 'Bergamot', 'Lemon'],
    middleNotes: ['Tuberose', 'Jasmine Sambac', 'Orange Blossom', 'Orris'],
    baseNotes: ['Tonka Bean', 'Cacao', 'Vanilla', 'Praline', 'Sandalwood'],
  },
  'Oudessa': {
    longevity: '8-12',
    strength: 'Strong',
    bestTime: 'Night',
    topNotes: ['Lychee', 'Saffron'],
    middleNotes: ['Rose', 'Oud'],
    baseNotes: ['Amber', 'Musk'],
  },
  'Ferox': {
    longevity: '6-9',
    strength: 'Strong',
    bestTime: 'Anytime',
    topNotes: ['Calabrian Bergamot', 'Pepper'],
    middleNotes: ['Sichuan Pepper', 'Lavender', 'Geranium', 'Elemi'],
    baseNotes: ['Ambroxan', 'Cedar', 'Labdanum'],
  },
  'Umbra': {
    longevity: '8-12',
    strength: 'Strong',
    bestTime: 'Night',
    topNotes: ['Green Notes', 'Coffee'],
    middleNotes: ['Oud', 'Incense', 'Tobacco'],
    baseNotes: ['Resins', 'Woody Notes'],
  },
  'Eloria': {
    longevity: '6-8',
    strength: 'Moderate',
    bestTime: 'Morning',
    topNotes: ['Ylang-Ylang', 'Bergamot'],
    middleNotes: ['Jasmine', 'Damascus Rose'],
    baseNotes: ['Musk', 'Sandalwood'],
  },
  'Vaillant': {
    longevity: '6-9',
    strength: 'Strong',
    bestTime: 'Night',
    topNotes: ['Pink Pepper', 'Cardamom', 'Violet Leaf'],
    middleNotes: ['Sage', 'Lavender'],
    baseNotes: ['Chestnut', 'Vanilla', 'Amberwood'],
  },
  'Alexandrite': {
    longevity: '8-12',
    strength: 'Strong',
    bestTime: 'Party',
    topNotes: ['Apple', 'Lily of the Valley', 'Rosewood'],
    middleNotes: ['Rose', 'Cedar'],
    baseNotes: ['Vanilla', 'Amber', 'Sandalwood', 'Oud', 'Musk'],
  },
  'Exalt': {
    longevity: '5-7',
    strength: 'Moderate',
    bestTime: 'Night',
    topNotes: ['Spices', 'Incense'],
    middleNotes: ['Amber', 'Oud'],
    baseNotes: ['Musk', 'Sandalwood'],
  },
  'Carmine': {
    longevity: '6-9',
    strength: 'Strong',
    bestTime: 'Party',
    topNotes: ['Saffron', 'Jasmine'],
    middleNotes: ['Amberwood', 'Ambergris'],
    baseNotes: ['Fir Resin', 'Cedar'],
  },
  'Velara': {
    longevity: '6-9',
    strength: 'Strong',
    bestTime: 'Anytime',
    topNotes: ['Lavender', 'Mandarin Orange', 'Blackcurrant'],
    middleNotes: ['Jasmine Sambac', 'Orange Blossom'],
    baseNotes: ['Madagascar Vanilla', 'Musk', 'Ambergris', 'Cedar'],
  },
};

async function update() {
  const snapshot = await db.collection('products').get();
  if (snapshot.empty) {
    console.log('No products found.');
    process.exit(0);
  }

  const batch = db.batch();
  let updated = 0;
  const missing = new Set();

  snapshot.docs.forEach((doc) => {
    const name = doc.data().name;
    const d = details[name];
    if (d) {
      batch.update(doc.ref, d);
      updated++;
    } else {
      missing.add(name);
    }
  });

  await batch.commit();
  console.log(`✓ Updated ${updated} product documents`);
  if (missing.size > 0) {
    console.log('⚠ No data found for:', [...missing].join(', '));
  }
  process.exit(0);
}

update().catch((err) => {
  console.error('Update failed:', err);
  process.exit(1);
});
