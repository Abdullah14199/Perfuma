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
    name: 'Noctura',
    brand: 'Yves Saint Laurent',
    category: 'Oriental',
    gender: 'Women',
    season: 'Autumn',
    imageUrl: fimg(25324),
    description:
      'A bold, sensual fragrance that opens with pink pepper and orange blossom before a heart of dark coffee and jasmine, settling into a warm vanilla and patchouli base. Daring and feminine. Inspired by Black Opium by Yves Saint Laurent.',
  },
  {
    name: 'Aquora',
    brand: 'Paco Rabanne',
    category: 'Aquatic',
    gender: 'Men',
    season: 'Summer',
    imageUrl: fimg(18471),
    description:
      'An electrifying fragrance for the modern champion. Fresh sea notes and grapefruit ignite a magnetic blend of jasmine and guaiac wood, anchored by a powerful ambergris base. Inspired by Invictus by Paco Rabanne.',
  },
  {
    name: 'Kahraman',
    brand: 'Lattafa Perfumes',
    category: 'Oriental',
    gender: 'Unisex',
    season: 'Winter',
    imageUrl: fimg(75805),
    description:
      'A luxurious oriental-spicy unisex perfume combining precious spices, the warmth of woody notes, and the softness of vanilla, with dates and praline in its heart. Rich and long-lasting. Inspired by Khamra by Lattafa Perfumes.',
  },
  {
    name: 'Audace',
    brand: 'Jean Paul Gaultier',
    category: 'Floral',
    gender: 'Women',
    season: 'Autumn',
    imageUrl: fimg(45651),
    description:
      'A scandalously seductive fragrance that opens with bright blood orange before revealing a rich heart of gardenia and honey, grounded in earthy patchouli and vetiver. Inspired by Scandal by Jean Paul Gaultier.',
  },
  {
    name: 'Argenta',
    brand: 'Jacques Bogart',
    category: 'Woody',
    gender: 'Men',
    season: 'Winter',
    imageUrl: fimg(7794),
    description:
      'A bold masculine blend of citrus and spice. Orange blossom and lemon open the fragrance, giving way to a spiced lavender and cardamom heart, settling into warm tonka bean and teak wood. Inspired by Silver Scent by Jacques Bogart.',
  },
  {
    name: 'Elyon',
    brand: 'Parfums de Marly',
    category: 'Oriental',
    gender: 'Unisex',
    season: 'Autumn',
    imageUrl: fimg(39314),
    description:
      'A masterful niche fragrance blending crisp apple and lavender with floral heart notes of violet and jasmine, anchored by rich vanilla, sandalwood, and a caramelized spice base. Inspired by Layton by Parfums de Marly.',
  },
  {
    name: 'Seraphine',
    brand: "Victoria's Secret",
    category: 'Floral',
    gender: 'Women',
    season: 'Spring',
    imageUrl: fimg(39089),
    description:
      "Sensual and alluring, this romantic fragrance opens with mandarin blossom and blackberry, blooms into a heart of water lily, peony, and orchid, and fades into warm musk and sandalwood. Inspired by Love is Heavenly by Victoria's Secret.",
  },
  {
    name: 'Florinda',
    brand: 'Gucci',
    category: 'Floral',
    gender: 'Women',
    season: 'Spring',
    imageUrl: fimg(7610),
    description:
      'A timeless feminine bouquet celebrating the beauty of nature. Delicate peony and citrus bloom into a rich floral heart of rose and osmanthus, lingering with a soft woody musk trail. Inspired by Flora by Gucci.',
  },
  {
    name: 'Yasmara',
    brand: 'Lattafa Perfumes',
    category: 'Oriental',
    gender: 'Women',
    season: 'Summer',
    imageUrl: fimg(76880),
    description:
      'An exquisite Arabic perfume with tropical aromas and elegant floral notes. Orchid and tangerine open to a gourmand fruit heart, warming into a rich vanilla, musk, and sandalwood finish. Inspired by Yara by Lattafa Perfumes.',
  },
  {
    name: 'Ipsara',
    brand: 'Yves Saint Laurent',
    category: 'Woody',
    gender: 'Men',
    season: 'Autumn',
    imageUrl: fimg(84094),
    description:
      'A modern masculine fragrance blending rum and bergamot with an aromatic heart of cardamom and coffee, grounded in warm sandalwood and vetiver for an aura of quiet self-confidence. Inspired by MYSLF by Yves Saint Laurent.',
  },
  {
    name: 'Vanoire',
    brand: 'Kayali Fragrances',
    category: 'Oriental',
    gender: 'Women',
    season: 'Winter',
    imageUrl: fimg(52616),
    description:
      'Sweet, cozy, and warm — this iconic fragrance celebrates vanilla with Madagascan vanilla orchid, jasmine, brown sugar, amber woods, patchouli, and tonka for a perfectly balanced gourmand scent. Inspired by Vanilla 28 by Kayali Fragrances.',
  },
  {
    name: 'Savanne',
    brand: 'Jaguar',
    category: 'Fresh',
    gender: 'Men',
    season: 'Summer',
    imageUrl: fimg(6809),
    description:
      'A refreshing aromatic fragrance blending bergamot, mandarin, and lavender with a spiced ginger and orange blossom heart over a base of luxurious sandalwood, benzoin, and white musk. Inspired by Jaguar Classic by Jaguar.',
  },
  {
    name: 'Rebelle',
    brand: 'Carolina Herrera',
    category: 'Floral',
    gender: 'Women',
    season: 'Autumn',
    imageUrl: fimg(39681),
    description:
      'An irresistible duality of light and darkness. Golden jasmine and warm almond open into a rich heart of tuberose, all resting on a seductive base of tonka bean, cacao, and vanilla. Inspired by Good Girl by Carolina Herrera.',
  },
  {
    name: 'Oudessa',
    brand: 'Arabian Oud',
    category: 'Oriental',
    gender: 'Unisex',
    season: 'Winter',
    imageUrl: fimg(26776),
    description:
      'A sumptuous blend of precious oud wood and blooming roses, enriched with warm saffron and lychee. An opulent, long-lasting oriental fragrance that leaves an unforgettable impression. Inspired by Oud Bouquet by Arabian Oud.',
  },
  {
    name: 'Ferox',
    brand: 'Dior',
    category: 'Fresh',
    gender: 'Men',
    season: 'Autumn',
    imageUrl: fimg(31861),
    description:
      'Raw and noble, this iconic fragrance opens with a radiant burst of bergamot and Sichuan pepper, grounded in a powerful ambroxan base that evokes the rugged beauty of vast open landscapes. Inspired by Sauvage by Dior.',
  },
  {
    name: 'Umbra',
    brand: 'Nasomatto',
    category: 'Woody',
    gender: 'Unisex',
    season: 'Winter',
    imageUrl: 'https://ramfabeauty.com/cdn/shop/files/black-afgano-edp-perfume-unisex-nasomatto-599046.jpg?v=1764415268&width=3000',
    description:
      'A deep, intoxicating oriental fragrance anchored by precious oud and cedar. Jasmine and ginger add a floral spice heart, while saffron and patchouli create a rich, warm, lasting finish. Inspired by Black Afgano by Nasomatto.',
  },
  {
    name: 'Eloria',
    brand: 'Dior',
    category: 'Floral',
    gender: 'Women',
    season: 'Spring',
    imageUrl: fimg(210),
    description:
      "Timeless feminine elegance in a bottle. This luminous floral masterpiece captures the golden essence of jasmine, rose, and ylang-ylang, softened by a trail of warm musk and sandalwood. Inspired by J'adore by Dior.",
  },
  {
    name: 'Vaillant',
    brand: 'Emporio Armani',
    category: 'Oriental',
    gender: 'Men',
    season: 'Winter',
    imageUrl: fimg(45258),
    description:
      'A warm, spicy fragrance representing modern masculine confidence. Pink pepper and cardamom open to a heart of sage and lavender, settling into caramelized chestnut, vanilla, and amberwood. Inspired by Stronger With You by Emporio Armani.',
  },
  {
    name: 'Alexandrite',
    brand: 'Xerjoff',
    category: 'Oriental',
    gender: 'Unisex',
    season: 'Winter',
    imageUrl: fimg(17786),
    description:
      'A luxurious niche fragrance paying tribute to ancient Alexandria. Citrus and floral top notes bloom into a rich oriental heart of rose and lily of the valley, resting on vanilla and sandalwood. Inspired by Alexandria II by Xerjoff.',
  },
  {
    name: 'Exalt',
    brand: 'Paco Rabanne',
    category: 'Woody',
    gender: 'Men',
    season: 'Winter',
    imageUrl: fimg(13805),
    description:
      "A captivating dark oriental fragrance with deep oud and resinous amber. Rich spices and smoky incense create an aura of mystery, while a warm musk and sandalwood base ensures a lasting signature. Inspired by Black L'Exces by Paco Rabanne.",
  },
  {
    name: 'Carmine',
    brand: 'Fragrance World',
    category: 'Oriental',
    gender: 'Unisex',
    season: 'Winter',
    imageUrl: fimg(107710),
    description:
      'This mesmerizing fragrance weaves saffron and jasmine with warm amberwood and cedar, creating a radiant, unforgettable unisex signature. Inspired by Baccarat Rouge 540 by Maison Francis Kurkdjian.',
  },
  {
    name: 'Velara',
    brand: 'Yves Saint Laurent',
    category: 'Floral',
    gender: 'Women',
    season: 'Spring',
    imageUrl: 'https://www.faces.eg/dw/image/v2/BJSM_PRD/on/demandware.static/-/Sites-faces-master-catalog/default/dw345379dd/product/3614272648425_main/3614272648425_main.jpg?sw=800&sh=800',
    description:
      'A floral fragrance of freedom. Lavender and blackcurrant open into a heart of jasmine sambac and orange blossom, settling into a warm base of Madagascar vanilla, musk, and ambergris — bold, radiant, and unapologetically free. Inspired by Libre by Yves Saint Laurent.',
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
