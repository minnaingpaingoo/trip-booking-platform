/**
 * Uploads existing local catalog images from Admin/packimages, Admin/subcatimages,
 * and Admin/addverimages to Cloudinary (dq4rwikpu) using the dedicated unsigned
 * presets (`packages` and `advertisements`) and updates the corresponding Cloud
 * Firestore documents (`packages`, `subcategories`, `advertisements`) with their
 * live Cloudinary `secure_url` values.
 *
 * Usage:
 *   node tools/migrate_images_to_cloudinary.js
 */

const fs = require('fs');
const path = require('path');

const CLOUD_NAME = 'dq4rwikpu';
const ASSET_FOLDER = 'trip-booking-platform';
const FIREBASE_PROJECT_ID = 'trip-booking-platform-ddb2b';

const ROOT_DIR = path.resolve(__dirname, '..');
const SEARCH_DIRS = {
  packages: [
    path.join(ROOT_DIR, 'Admin', 'packimages'),
    path.join(ROOT_DIR, 'Admin', 'subcatimages'),
    path.join(ROOT_DIR, 'Admin', 'img'),
  ],
  advertisements: [
    path.join(ROOT_DIR, 'Admin', 'addverimages'),
    path.join(ROOT_DIR, 'Admin', 'packimages'),
    path.join(ROOT_DIR, 'Admin', 'img'),
  ],
};

function buildFileIndex(dirs) {
  const index = new Map();
  for (const dir of dirs) {
    if (!fs.existsSync(dir)) continue;
    for (const entry of fs.readdirSync(dir)) {
      const fullPath = path.join(dir, entry);
      if (!fs.statSync(fullPath).isFile()) continue;
      const lower = entry.toLowerCase();
      if (!index.has(lower)) {
        index.set(lower, fullPath);
      }
    }
  }
  return index;
}

function sanitizePublicId(filename) {
  const base = path.parse(filename).name;
  return base
    .toLowerCase()
    .replace(/[^a-z0-9_-]+/g, '_')
    .replace(/^_+|_+$/g, '')
    .slice(0, 80) || 'img';
}

function guessMimeType(filename) {
  const ext = path.extname(filename).toLowerCase();
  if (ext === '.png') return 'image/png';
  if (ext === '.webp') return 'image/webp';
  if (ext === '.gif') return 'image/gif';
  return 'image/jpeg';
}

async function uploadToCloudinary(filePath, folder, preset) {
  const fileName = path.basename(filePath);
  const bytes = fs.readFileSync(filePath);
  const blob = new Blob([bytes], { type: guessMimeType(fileName) });

  const form = new FormData();
  form.append('file', blob, fileName);
  form.append('upload_preset', preset);
  form.append('folder', `${ASSET_FOLDER}/${folder}`);
  form.append('public_id', sanitizePublicId(fileName));

  const res = await fetch(
    `https://api.cloudinary.com/v1_1/${CLOUD_NAME}/image/upload`,
    { method: 'POST', body: form }
  );

  const text = await res.text();
  if (!res.ok) {
    throw new Error(`Cloudinary upload failed for ${fileName} (${res.status}): ${text}`);
  }

  const json = JSON.parse(text);
  return json.secure_url || json.url;
}

async function listFirestoreDocs(collection) {
  const url = `https://firestore.googleapis.com/v1/projects/${FIREBASE_PROJECT_ID}/databases/(default)/documents/${collection}?pageSize=200`;
  const res = await fetch(url);
  if (!res.ok) {
    throw new Error(`Firestore list ${collection} failed (${res.status}): ${await res.text()}`);
  }
  const data = await res.json();
  return data.documents || [];
}

async function patchFirestoreFields(docName, fieldUpdates) {
  const fieldPaths = Object.keys(fieldUpdates);
  const maskQuery = fieldPaths
    .map((k) => `updateMask.fieldPaths=${encodeURIComponent(k)}`)
    .join('&');
  const url = `https://firestore.googleapis.com/v1/${docName}?${maskQuery}`;

  const fields = {};
  for (const [k, v] of Object.entries(fieldUpdates)) {
    fields[k] = { stringValue: v };
  }

  const res = await fetch(url, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ fields }),
  });

  if (!res.ok) {
    throw new Error(`Firestore patch ${docName} failed (${res.status}): ${await res.text()}`);
  }
}

async function migrateCollection({ collection, imageFields, folder, preset, fileIndex, uploadCache }) {
  console.log(`\n---> Processing '${collection}' (preset=${preset}, folder=${ASSET_FOLDER}/${folder})...`);
  const docs = await listFirestoreDocs(collection);
  let patchedDocs = 0;
  let uploadedCount = 0;
  let missingCount = 0;

  for (const doc of docs) {
    const docId = doc.name.split('/').pop();
    const fields = doc.fields || {};
    const updates = {};

    for (const fieldName of imageFields) {
      const currentVal = fields[fieldName]?.stringValue?.trim();
      if (!currentVal) continue;
      if (currentVal.startsWith('https://res.cloudinary.com/')) continue;

      const lookupName = path.basename(currentVal).toLowerCase();
      const cacheKey = `${folder}:${lookupName}`;

      if (uploadCache.has(cacheKey)) {
        updates[fieldName] = uploadCache.get(cacheKey);
        continue;
      }

      const localPath = fileIndex.get(lookupName);
      if (!localPath) {
        console.warn(`  [MISSING] ${collection}/${docId}.${fieldName} -> "${currentVal}" not found locally`);
        missingCount++;
        continue;
      }

      const secureUrl = await uploadToCloudinary(localPath, folder, preset);
      uploadCache.set(cacheKey, secureUrl);
      updates[fieldName] = secureUrl;
      uploadedCount++;
      console.log(`  [UPLOADED] ${path.basename(localPath)} -> ${secureUrl}`);
    }

    if (Object.keys(updates).length > 0) {
      await patchFirestoreFields(doc.name, updates);
      patchedDocs++;
      console.log(`  [PATCHED] ${collection}/${docId} (${Object.keys(updates).join(', ')})`);
    }
  }

  console.log(
    `Done '${collection}': uploaded ${uploadedCount} unique image(s), patched ${patchedDocs} doc(s), missing ${missingCount}.`
  );
}

async function main() {
  console.log('==============================================================');
  console.log(`Trip Booking Platform: Local Catalog Images -> Cloudinary (${CLOUD_NAME})`);
  console.log('==============================================================');

  const pkgIndex = buildFileIndex(SEARCH_DIRS.packages);
  const adIndex = buildFileIndex(SEARCH_DIRS.advertisements);
  const uploadCache = new Map();

  await migrateCollection({
    collection: 'subcategories',
    imageFields: ['picture'],
    folder: 'packages',
    preset: 'packages',
    fileIndex: pkgIndex,
    uploadCache,
  });

  await migrateCollection({
    collection: 'packages',
    imageFields: ['picture1', 'picture2', 'picture3'],
    folder: 'packages',
    preset: 'packages',
    fileIndex: pkgIndex,
    uploadCache,
  });

  await migrateCollection({
    collection: 'advertisements',
    imageFields: ['picture'],
    folder: 'advertisements',
    preset: 'advertisements',
    fileIndex: adIndex,
    uploadCache,
  });

  console.log('\nAll catalog images migrated to Cloudinary successfully!');
}

main().catch((err) => {
  console.error('\n[ERROR]', err.message);
  process.exit(1);
});
