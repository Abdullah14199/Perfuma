// Firestore product seeder — run with: node seed_products.js
// Requires: npm install firebase-admin
// Place your Firebase service account JSON next to this file as service-account.json

const { initializeApp, cert } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const serviceAccount = require('./service-account.json');

initializeApp({ credential: cert(serviceAccount) });

const db = getFirestore();

// App categories: Floral | Oriental | Fresh | Woody | Citrus | Aquatic
// Fragrantica full-size bottle images
const fimg = (id) => `https://fimgs.net/mdimg/perfume/o.${id}.jpg`;
// Fallback for local/unknown brands
const pimg = (seed) => `https://picsum.photos/seed/${seed}/375/500`;

const perfumes = [
  {
    name: 'Black Opium',
    brand: 'Yves Saint Laurent',
    category: 'Oriental',
    gender: 'Women',
    season: 'Autumn',
    imageUrl: fimg(25324),
    description:
      'A bold, sensual fragrance that opens with pink pepper and orange blossom before a heart of dark coffee and jasmine, settling into a warm vanilla and patchouli base. Daring and feminine.',
  },
  {
    name: 'Invictus',
    brand: 'Paco Rabanne',
    category: 'Aquatic',
    gender: 'Men',
    season: 'Summer',
    imageUrl: fimg(18471),
    description:
      'An electrifying fragrance for the modern champion. Fresh sea notes and grapefruit ignite a magnetic blend of jasmine and guaiac wood, anchored by a powerful ambergris base.',
  },
  {
    name: 'خمرة (Khamra)',
    brand: 'Lattafa Perfumes',
    category: 'Oriental',
    gender: 'Unisex',
    season: 'Winter',
    imageUrl: fimg(75805),
    description:
      'A luxurious oriental-spicy unisex perfume combining precious spices, the warmth of woody notes, and the softness of vanilla, with dates and praline in its heart. Rich and long-lasting.',
  },
  {
    name: 'Scandal',
    brand: 'Jean Paul Gaultier',
    category: 'Floral',
    gender: 'Women',
    season: 'Autumn',
    imageUrl: fimg(45651),
    description:
      'A scandalously seductive fragrance that opens with bright blood orange before revealing a rich heart of gardenia and honey, grounded in earthy patchouli and vetiver.',
  },
  {
    name: 'Silver Scent',
    brand: 'Jacques Bogart',
    category: 'Woody',
    gender: 'Men',
    season: 'Winter',
    imageUrl: fimg(7794),
    description:
      'A bold masculine blend of citrus and spice. Orange blossom and lemon open the fragrance, giving way to a spiced lavender and cardamom heart, settling into warm tonka bean and teak wood.',
  },
  {
    name: 'Layton',
    brand: 'Parfums de Marly',
    category: 'Oriental',
    gender: 'Unisex',
    season: 'Autumn',
    imageUrl: fimg(39314),
    description:
      'A masterful niche fragrance blending crisp apple and lavender with floral heart notes of violet and jasmine, anchored by rich vanilla, sandalwood, and a caramelized spice base.',
  },
  {
    name: 'Love is Heavenly',
    brand: "Victoria's Secret",
    category: 'Floral',
    gender: 'Women',
    season: 'Spring',
    imageUrl: fimg(39089),
    description:
      'Sensual and alluring, this romantic fragrance opens with mandarin blossom and blackberry, blooms into a heart of water lily, peony, and orchid, and fades into warm musk and sandalwood.',
  },
  {
    name: 'Gucci Flora',
    brand: 'Gucci',
    category: 'Floral',
    gender: 'Women',
    season: 'Spring',
    imageUrl: fimg(7610),
    description:
      'A timeless feminine bouquet celebrating the beauty of nature. Delicate peony and citrus bloom into a rich floral heart of rose and osmanthus, lingering with a soft woody musk trail.',
  },
  {
    name: 'Yara',
    brand: 'Lattafa Perfumes',
    category: 'Oriental',
    gender: 'Women',
    season: 'Summer',
    imageUrl: fimg(76880),
    description:
      'An exquisite Arabic perfume with tropical aromas and elegant floral notes. Orchid and tangerine open to a gourmand fruit heart, warming into a rich vanilla, musk, and sandalwood finish.',
  },
  {
    name: 'MYSLF',
    brand: 'Yves Saint Laurent',
    category: 'Woody',
    gender: 'Men',
    season: 'Autumn',
    imageUrl: fimg(84094),
    description:
      'A modern masculine fragrance blending rum and bergamot with an aromatic heart of cardamom and coffee, grounded in warm sandalwood and vetiver for an aura of quiet self-confidence.',
  },
  {
    name: 'Kayali Vanilla 28',
    brand: 'Kayali Fragrances',
    category: 'Oriental',
    gender: 'Women',
    season: 'Winter',
    imageUrl: fimg(52616),
    description:
      'Sweet, cozy, and warm — this iconic fragrance celebrates vanilla with Madagascan vanilla orchid, jasmine, brown sugar, amber woods, patchouli, and tonka for a perfectly balanced gourmand scent.',
  },
  {
    name: 'Jaguar Classic',
    brand: 'Jaguar',
    category: 'Fresh',
    gender: 'Men',
    season: 'Summer',
    imageUrl: fimg(6809),
    description:
      'A refreshing aromatic fragrance blending bergamot, mandarin, and lavender with a spiced ginger and orange blossom heart over a base of luxurious sandalwood, benzoin, and white musk.',
  },
  {
    name: 'Good Girl',
    brand: 'Carolina Herrera',
    category: 'Floral',
    gender: 'Women',
    season: 'Autumn',
    imageUrl: fimg(39681),
    description:
      'An irresistible duality of light and darkness. Golden jasmine and warm almond open into a rich heart of tuberose, all resting on a seductive base of tonka bean, cacao, and vanilla.',
  },
  {
    name: 'Oud Bouquet',
    brand: 'Arabian Oud',
    category: 'Oriental',
    gender: 'Unisex',
    season: 'Winter',
    imageUrl: fimg(26776),
    description:
      'A sumptuous blend of precious oud wood and blooming roses, enriched with warm saffron and lychee. An opulent, long-lasting oriental fragrance that leaves an unforgettable impression.',
  },
  {
    name: 'Sauvage',
    brand: 'Dior',
    category: 'Fresh',
    gender: 'Men',
    season: 'Autumn',
    imageUrl: fimg(31861),
    description:
      'Raw and noble, this iconic fragrance opens with a radiant burst of bergamot and Sichuan pepper, grounded in a powerful ambroxan base that evokes the rugged beauty of vast open landscapes.',
  },
  {
    name: 'Black Afghano',
    brand: 'Nasomatto',
    category: 'Woody',
    gender: 'Unisex',
    season: 'Winter',
    imageUrl: 'https://ramfabeauty.com/cdn/shop/files/black-afgano-edp-perfume-unisex-nasomatto-599046.jpg?v=1764415268&width=3000',
    description:
      'A deep, intoxicating oriental fragrance anchored by precious oud and cedar. Jasmine and ginger add a floral spice heart, while saffron and patchouli create a rich, warm, lasting finish.',
  },
  {
    name: "J'adore",
    brand: 'Dior',
    category: 'Floral',
    gender: 'Women',
    season: 'Spring',
    imageUrl: fimg(210),
    description:
      'Timeless feminine elegance in a bottle. This luminous floral masterpiece captures the golden essence of jasmine, rose, and ylang-ylang, softened by a trail of warm musk and sandalwood.',
  },
  {
    name: 'Stronger With You',
    brand: 'Emporio Armani',
    category: 'Oriental',
    gender: 'Men',
    season: 'Winter',
    imageUrl: fimg(45258),
    description:
      'A warm, spicy fragrance representing modern masculine confidence. Pink pepper and cardamom open to a heart of sage and lavender, settling into caramelized chestnut, vanilla, and amberwood.',
  },
  {
    name: 'Alexandria II',
    brand: 'Xerjoff',
    category: 'Oriental',
    gender: 'Unisex',
    season: 'Winter',
    imageUrl: fimg(17786),
    description:
      'A luxurious niche fragrance paying tribute to ancient Alexandria. Citrus and floral top notes bloom into a rich oriental heart of rose and lily of the valley, resting on vanilla and sandalwood.',
  },
  {
    name: "Black L'Exces",
    brand: 'Paco Rabanne',
    category: 'Woody',
    gender: 'Men',
    season: 'Winter',
    imageUrl: fimg(13805),
    description:
      'A captivating dark oriental fragrance with deep oud and resinous amber. Rich spices and smoky incense create an aura of mystery, while a warm musk and sandalwood base ensures a lasting signature.',
  },
  {
    name: 'Bakarat Rouge',
    brand: 'Fragrance World',
    category: 'Oriental',
    gender: 'Unisex',
    season: 'Winter',
    imageUrl: fimg(107710),
    description:
      'Inspired by the celebrated Baccarat Rouge 540, this mesmerizing fragrance weaves saffron and jasmine with warm amberwood and cedar, creating a radiant, unforgettable unisex signature.',
  },
];

const volumes = [
  { volume: '50ml', price: 500.0 },
  { volume: '100ml', price: 850.0 },
];

async function deleteAllProducts() {
  const snapshot = await db.collection('products').get();
  if (snapshot.empty) return;
  const batch = db.batch();
  snapshot.docs.forEach((doc) => batch.delete(doc.ref));
  await batch.commit();
  console.log(`✓ Deleted ${snapshot.size} existing products`);
}

async function seed() {
  await deleteAllProducts();

  const batch = db.batch();
  let count = 0;

  for (const perfume of perfumes) {
    for (const v of volumes) {
      const ref = db.collection('products').doc();
      batch.set(ref, {
        name: perfume.name,
        brand: perfume.brand,
        category: perfume.category,
        gender: perfume.gender,
        season: perfume.season,
        description: perfume.description,
        imageUrl: perfume.imageUrl,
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
  console.log(`✓ Seeded ${count} products (${perfumes.length} perfumes × 2 volumes)`);
  process.exit(0);
}

seed().catch((err) => {
  console.error('Seed failed:', err);
  process.exit(1);
});
