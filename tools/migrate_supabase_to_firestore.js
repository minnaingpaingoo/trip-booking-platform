/**
 * Migrate Categories, Packages (including is_popular), and Advertisements (Sponsors)
 * from Supabase PostgreSQL into Cloud Firestore (`trip-booking-platform-ddb2b`).
 *
 * Zero external dependencies — uses built-in Node.js fetch (Node 18+).
 *
 * Usage:
 *   node tools/migrate_supabase_to_firestore.js
 *   node tools/migrate_supabase_to_firestore.js --dry-run
 *   node tools/migrate_supabase_to_firestore.js --seed-only
 *
 * Optional environment overrides:
 *   SUPABASE_URL=...
 *   SUPABASE_ANON_KEY=...
 *   FIREBASE_PROJECT_ID=trip-booking-platform-ddb2b
 *   FIRESTORE_ACCESS_TOKEN=<gcloud auth print-access-token>
 */

const SUPABASE_URL =
  process.env.SUPABASE_URL || 'https://qzfvfypclmrvojiblusw.supabase.co';
const SUPABASE_ANON_KEY =
  process.env.SUPABASE_ANON_KEY ||
  'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InF6ZnZmeXBjbG1ydm9qaWJsdXN3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTE2MzIwNjAsImV4cCI6MjEwNzIwODA2MH0.8q5VgEDvC3UIyqN4GkvvBuUCkdSv2bvey024CuWwYnM';
const FIREBASE_PROJECT_ID =
  process.env.FIREBASE_PROJECT_ID || 'trip-booking-platform-ddb2b';
const FIRESTORE_ACCESS_TOKEN = process.env.FIRESTORE_ACCESS_TOKEN || '';

const args = new Set(process.argv.slice(2));
const DRY_RUN = args.has('--dry-run');
const SEED_ONLY = args.has('--seed-only');

const SEED_DATA = {
  categories: [
    { id: 1, name: 'Family Tours' },
    { id: 2, name: 'Hiking Tours' },
    { id: 3, name: 'Beach Relax Tours' },
    { id: 4, name: 'Special Event Tours' },
    { id: 5, name: 'Island Tours' },
  ],
  subcategories: [
    { id: 11, name: 'Family Tours in Kachin State', category_id: 1, picture: 'Kachin.jpg', detail: 'Kachin State' },
    { id: 12, name: 'Family Tours in Mon State', category_id: 1, picture: 'viber_image_2023-08-06_13-08-55-304.jpg', detail: 'Mon State' },
    { id: 13, name: 'Family Tours in Kayin State', category_id: 1, picture: 'AMAZING-CAVE-600-x-400.jpg', detail: 'Kayin State' },
    { id: 14, name: 'Family Tours in Mandalay Region', category_id: 1, picture: '5cf4979832089.png', detail: 'Mandalay Region' },
    { id: 15, name: 'Family Tours in Sagaing Region Myanmar', category_id: 1, picture: 'kaung-hmu-daw-1600x1199.jpg', detail: 'Sagaing Region' },
    { id: 16, name: 'Hiking Tours in Kayin State', category_id: 2, picture: 'Hpa-An-Myanmar-Burma_002.jpg', detail: 'Kayin State' },
    { id: 17, name: 'Hiking Tours in Mon State', category_id: 2, picture: 'kyaikhtiyoe (2).jpg', detail: 'Mon State' },
    { id: 18, name: 'Special Event Tours in Shan State', category_id: 4, picture: 'myanmar-treasure-resorts.jpg', detail: 'Shan State' },
    { id: 19, name: 'Special Event Tours in Mandalay Region', category_id: 4, picture: 'Pyioolwin.jpg', detail: 'Mandalay Region' },
    { id: 21, name: 'Beach Relax Tours in Ayeyarwady Region', category_id: 3, picture: 'ngwe saung1.jpg', detail: 'Ayeyarwady Region' },
    { id: 22, name: 'Beach Relax Tours in Rakhine State', category_id: 3, picture: 'Ngapali.jpg', detail: 'Rakhine State' },
    { id: 24, name: 'Special Event Tours in Mon State Myanmar', category_id: 4, picture: 'Kyaikhtiyoe.jpg', detail: 'Mon State' },
    { id: 25, name: 'Island Tours in Tanintharyi Region', category_id: 5, picture: 'Kawthaung.jpg', detail: 'Tanintharyi Region' },
    { id: 26, name: 'Beach Relax Tours in Tanintharyi Region', category_id: 3, picture: 'viber_image_2023-08-07_16-07-12-399.jpg', detail: 'Tanintharyi' },
  ],
  car_prices: [
    { id: 1, package_id: 13, car1_price: 350000, car2_price: 700000, car3_price: 1500000 },
    { id: 3, package_id: 14, car1_price: 600000, car2_price: 1500000, car3_price: 2500000 },
    { id: 4, package_id: 15, car1_price: 600000, car2_price: 1200000, car3_price: 2500000 },
    { id: 5, package_id: 18, car1_price: 800000, car2_price: 1500000, car3_price: 3000000 },
    { id: 6, package_id: 20, car1_price: 650000, car2_price: 1200000, car3_price: 2000000 },
    { id: 7, package_id: 19, car1_price: 1000000, car2_price: 1700000, car3_price: 4000000 },
  ],
  trip_dates: [
    { id: 9, subcategory_id: 19, package_id: 17, departure_date: '2024-12-15' },
    { id: 10, subcategory_id: 16, package_id: 31, departure_date: '2024-08-23' },
    { id: 21, subcategory_id: 21, package_id: 25, departure_date: '2024-08-18' },
    { id: 33, subcategory_id: 25, package_id: 29, departure_date: '2024-08-25' },
  ],
  packages: [
    {
      id: 13,
      name: 'Rolling in Hpa_an',
      category_id: 1,
      subcategory_id: 13,
      price: 200000,
      picture1: 'AMAZING-CAVE-600-x-400.jpg',
      picture2: 'hpa-an-myanmar.jpg',
      picture3: 'bayin_nyi_cave.jpg',
      detail:
        '2 Nights & 3 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, Can select car as you like, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink. Visiting Places: Bayin Nyi Cave, Yathae Pyan Cave, Kaw Gon Cave, Kyauk Kalap, Shwe Yin Myaw, Kyawkataung Cave, Sadan Cave and around Hpa-an.',
      no_of_days: 3,
      is_popular: true,
    },
    {
      id: 14,
      name: 'Bagan_Mount Popa',
      category_id: 1,
      subcategory_id: 14,
      price: 300000,
      picture1: 'popa.jpg',
      picture2: 'pxfuel (5).jpg',
      picture3: 'Bagan2.jpg',
      detail:
        '3 Nights & 4 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, Can select car as you like, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink, and boat fee. Visiting Places: Dhammangayi Temple, Shwezigon Pagoda, Ananda Temple, Sulamani Temple, Thatbyinnyi Temple, Htilominlo Temple, Lawkananda Temple, Manuha Temple and Mount Popa.',
      no_of_days: 4,
      is_popular: true,
    },
    {
      id: 16,
      name: 'Taunggyi Tazaungdaing Hot-air Balloons Festival',
      category_id: 4,
      subcategory_id: 18,
      price: 350000,
      picture1: 'BLOG-HERO-Taungy.jpg',
      picture2: 'banner-6365217a20593434bd5e7477-x800.jpg',
      picture3: 'viber_image_2023-08-07_14-59-35-235.jpg',
      detail:
        '2 Nights & 3 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink. Visiting Places: Festival Place, Suramuni Pagoda, Taunggyi Market, Mya Sein Taung Pagoda, Padamyar Cave, and other beautiful places.',
      no_of_days: 3,
      is_popular: true,
    },
    {
      id: 21,
      name: 'Mount Kyaikhtiyoe',
      category_id: 2,
      subcategory_id: 17,
      price: 75000,
      picture1: 'viber_image_2023-08-06_13-08-54-090.jpg',
      picture2: 'viber_image_2023-08-07_15-24-56-462.jpg',
      picture3: 'viber_image_2023-08-07_15-25-20-724.jpg',
      detail:
        '1 Nights & 2 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink. Visiting Places: Kyaikhtiyoe Pagoda, Hme Shin Taw Buddha Image, Tantharaye Mahar Bodi Sadi and Godama Buddha Pagoda.',
      no_of_days: 2,
      is_popular: true,
    },
    {
      id: 25,
      name: 'Ngwe Saung Beach',
      category_id: 3,
      subcategory_id: 21,
      price: 100000,
      picture1: 'ngwe saung2.jpg',
      picture2: 'ngwe-saung-beach.jpg',
      picture3: 'ngwe saung1.jpg',
      detail:
        '1 Nights & 2 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink.',
      no_of_days: 2,
      is_popular: true,
    },
  ],
  advertisements: [
    {
      id: 11,
      title: 'Cocacola Products',
      company_name: 'Cocacola Company Ltd',
      picture: 'cocacola upd.jpg',
      details: 'Cocacola Products',
    },
    {
      id: 12,
      title: 'Alexandre Christie Watch',
      company_name: 'Alexandre Christie Company Ltd',
      picture: 'ac watch upd.jpg',
      details: 'Alexandre Christie Watch',
    },
    {
      id: 13,
      title: 'LV Backbag',
      company_name: 'LV',
      picture: 'lv backbag upd.jpg',
      details: 'LV Backbag',
    },
    {
      id: 14,
      title: 'Oishi Snack',
      company_name: 'Oishi',
      picture: 'oishi1.jpg',
      details: 'Oishi Snack',
    },
    {
      id: 15,
      title: 'Royal-D Energy Drink',
      company_name: 'Royal-D',
      picture: 'Royal D upd.png',
      details: 'Royal-D Energy Drink',
    },
    {
      id: 16,
      title: 'Giordano Umbrella',
      company_name: 'Giordano',
      picture: 'giordano upd.png',
      details: 'Giordano Umbrella',
    },
    {
      id: 17,
      title: 'Adidas Shoe',
      company_name: 'Adidas',
      picture: 'adidas upd.png',
      details: 'Adidas',
    },
    {
      id: 18,
      title: 'Ray Ban Glasses',
      company_name: 'Ray Ban',
      picture: 'glasses.png',
      details: 'Ray Ban Glasses',
    },
  ],
  bookings: [],
};

function toFirestoreValue(value) {
  if (value === null || value === undefined) {
    return { nullValue: null };
  }
  if (typeof value === 'boolean') {
    return { booleanValue: value };
  }
  if (typeof value === 'number') {
    if (Number.isInteger(value)) {
      return { integerValue: String(value) };
    }
    return { doubleValue: value };
  }
  if (typeof value === 'string') {
    return { stringValue: value };
  }
  if (Array.isArray(value)) {
    return { arrayValue: { values: value.map(toFirestoreValue) } };
  }
  if (typeof value === 'object') {
    const fields = {};
    for (const [k, v] of Object.entries(value)) {
      fields[k] = toFirestoreValue(v);
    }
    return { mapValue: { fields } };
  }
  return { stringValue: String(value) };
}

function toFirestoreDocument(record) {
  const fields = {};
  for (const [key, value] of Object.entries(record)) {
    if (value !== undefined) {
      fields[key] = toFirestoreValue(value);
    }
  }
  return { fields };
}

async function fetchFromSupabase(table) {
  const url = `${SUPABASE_URL}/rest/v1/${table}?select=*&order=id.asc`;
  const res = await fetch(url, {
    headers: {
      apikey: SUPABASE_ANON_KEY,
      Authorization: `Bearer ${SUPABASE_ANON_KEY}`,
    },
  });

  if (!res.ok) {
    const body = await res.text();
    throw new Error(`Supabase GET ${table} failed (${res.status}): ${body}`);
  }

  return res.json();
}

async function writeToFirestore(collection, docId, record) {
  const encodedId = encodeURIComponent(String(docId));
  const url = `https://firestore.googleapis.com/v1/projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents/${collection}/${encodedId}`;

  const headers = { 'Content-Type': 'application/json' };
  if (FIRESTORE_ACCESS_TOKEN) {
    headers.Authorization = `Bearer ${FIRESTORE_ACCESS_TOKEN}`;
  }

  const res = await fetch(url, {
    method: 'PATCH',
    headers,
    body: JSON.stringify(toFirestoreDocument(record)),
  });

  if (!res.ok) {
    const body = await res.text();
    const err = new Error(
      `Firestore PATCH ${collection}/${docId} failed (${res.status}): ${body}`
    );
    err.status = res.status;
    throw err;
  }
}

async function loadTable(table) {
  if (SEED_ONLY) {
    console.log(`[Seed] Using built-in seed data for '${table}' (${SEED_DATA[table].length} rows)`);
    return SEED_DATA[table];
  }

  try {
    const rows = await fetchFromSupabase(table);
    if (Array.isArray(rows) && rows.length > 0) {
      console.log(`[Supabase] Fetched ${rows.length} rows from '${table}'`);
      return rows;
    }
    console.log(`[Supabase] '${table}' returned 0 rows; falling back to built-in seed data.`);
    return SEED_DATA[table];
  } catch (err) {
    console.warn(`[Warning] Could not read '${table}' from Supabase: ${err.message}`);
    console.log(`[Fallback] Using built-in seed data for '${table}' (${SEED_DATA[table].length} rows)`);
    return SEED_DATA[table];
  }
}

async function migrateCollection(collection, rows, normalizeFn) {
  console.log(`\n---> Migrating '${collection}' (${rows.length} documents)...`);
  let success = 0;

  for (const row of rows) {
    const normalized = normalizeFn(row);
    const docId = normalized.id;

    if (DRY_RUN) {
      console.log(`  [DRY RUN] ${collection}/${docId}:`, JSON.stringify(normalized));
      success++;
      continue;
    }

    await writeToFirestore(collection, docId, normalized);
    console.log(`  [OK] ${collection}/${docId}`);
    success++;
  }

  return success;
}

async function main() {
  console.log('==============================================================');
  console.log(`Trip Booking Platform: Supabase -> Cloud Firestore Migration`);
  console.log(`Target Firebase Project : ${FIREBASE_PROJECT_ID}`);
  console.log(`Mode                    : ${DRY_RUN ? 'DRY RUN' : 'LIVE WRITE'}`);
  console.log('==============================================================\n');

  const categories = await loadTable('categories');
  const subcategories = await loadTable('subcategories');
  const packages = await loadTable('packages');
  const carPrices = await loadTable('car_prices');
  const tripDates = await loadTable('trip_dates');
  const advertisements = await loadTable('advertisements');
  const bookings = await loadTable('bookings');

  const categoryNameById = new Map(
    categories.map((c) => [Number(c.id), String(c.name || '')])
  );

  try {
    const catCount = await migrateCollection('categories', categories, (c) => ({
      id: Number(c.id),
      name: String(c.name || ''),
    }));

    const subcatCount = await migrateCollection(
      'subcategories',
      subcategories,
      (s) => ({
        id: Number(s.id),
        name: String(s.name || ''),
        category_id: Number(s.category_id || 0),
        picture: s.picture ?? null,
        detail: s.detail ?? null,
      })
    );

    const pkgCount = await migrateCollection('packages', packages, (p) => ({
      id: Number(p.id),
      name: String(p.name || ''),
      category_id: Number(p.category_id || 0),
      subcategory_id: Number(p.subcategory_id || 0),
      price: Number(p.price || 0),
      picture1: p.picture1 ?? null,
      picture2: p.picture2 ?? null,
      picture3: p.picture3 ?? null,
      detail: String(p.detail || ''),
      no_of_days: Number(p.no_of_days || 1),
      category_name:
        p.category_name || categoryNameById.get(Number(p.category_id)) || null,
      is_popular: Boolean(p.is_popular),
    }));

    const carPriceCount = await migrateCollection(
      'car_prices',
      carPrices,
      (c) => ({
        id: Number(c.id),
        package_id: Number(c.package_id || 0),
        car1_price: Number(c.car1_price || 0),
        car2_price: Number(c.car2_price || 0),
        car3_price: Number(c.car3_price || 0),
      })
    );

    const tripDateCount = await migrateCollection(
      'trip_dates',
      tripDates,
      (d) => ({
        id: Number(d.id),
        subcategory_id:
          d.subcategory_id !== null && d.subcategory_id !== undefined
            ? Number(d.subcategory_id)
            : null,
        package_id: Number(d.package_id || 0),
        departure_date: String(d.departure_date || ''),
      })
    );

    const adCount = await migrateCollection(
      'advertisements',
      advertisements,
      (a) => ({
        id: Number(a.id),
        title: String(a.title || ''),
        company_name: String(a.company_name || ''),
        picture: String(a.picture || ''),
        details: a.details ?? null,
      })
    );

    const bookingCount = await migrateCollection(
      'bookings',
      bookings,
      (b) => ({
        id: Number(b.id),
        user_id: b.user_id ?? null,
        name: String(b.name || ''),
        email: String(b.email || ''),
        phone: String(b.phone || ''),
        package_id: Number(b.package_id || 0),
        package_name: String(b.package_name || ''),
        price: Number(b.price || 0),
        quantity: Number(b.quantity || 1),
        car_price: Number(b.car_price || 0),
        total_price: Number(b.total_price || 0),
        departure_date: String(b.departure_date || ''),
        arrival_date: String(b.arrival_date || ''),
        booking_date: String(b.booking_date || b.created_at || ''),
        message: b.message ?? null,
        status: Number(b.status ?? 0),
        cancel_by: b.cancel_by ?? null,
        signature_url: b.signature_url ?? null,
      })
    );

    console.log('\n==============================================================');
    console.log(
      `Done! Migrated ${catCount} categories, ${subcatCount} subcategories, ${pkgCount} packages, ${carPriceCount} car_prices, ${tripDateCount} trip_dates, ${adCount} advertisements, ${bookingCount} bookings.`
    );
    console.log('==============================================================');
  } catch (err) {
    console.error(`\n[ERROR] ${err.message}`);
    if (err.status === 403) {
      console.error('\nCloud Firestore returned 403 PERMISSION_DENIED.');
      console.error(
        'Either update Firestore Rules in Firebase Console to allow writes on categories/packages/advertisements,'
      );
      console.error(
        'or pass an admin OAuth token via FIRESTORE_ACCESS_TOKEN before re-running this script.'
      );
    }
    process.exit(1);
  }
}

main();
