-- ==========================================================
-- Trip Booking Platform - Supabase PostgreSQL Setup & Data
-- Paste this entire script into the Supabase SQL Editor and click "Run".
-- ==========================================================

-- 1. Table: categories
CREATE TABLE IF NOT EXISTS categories (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL
);

-- 2. Table: subcategories
CREATE TABLE IF NOT EXISTS subcategories (
    id SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    category_id INT REFERENCES categories(id) ON DELETE CASCADE,
    picture VARCHAR(255),
    detail TEXT
);

-- 3. Table: packages
CREATE TABLE IF NOT EXISTS packages (
    id SERIAL PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    category_id INT REFERENCES categories(id) ON DELETE CASCADE,
    subcategory_id INT REFERENCES subcategories(id) ON DELETE CASCADE,
    price BIGINT NOT NULL,
    picture1 VARCHAR(255),
    picture2 VARCHAR(255),
    picture3 VARCHAR(255),
    detail TEXT NOT NULL,
    no_of_days INT NOT NULL,
    is_popular BOOLEAN DEFAULT false
);

-- 4. Table: car_prices (Family Tour Vehicles)
CREATE TABLE IF NOT EXISTS car_prices (
    id SERIAL PRIMARY KEY,
    package_id INT REFERENCES packages(id) ON DELETE CASCADE,
    car1_price INT NOT NULL, -- Probox (max 4 tourists)
    car2_price INT NOT NULL, -- Combi (max 8 tourists)
    car3_price INT NOT NULL  -- Express (max 25 tourists)
);

-- 5. Table: trip_dates (Fixed scheduled departure dates)
CREATE TABLE IF NOT EXISTS trip_dates (
    id SERIAL PRIMARY KEY,
    subcategory_id INT REFERENCES subcategories(id) ON DELETE CASCADE,
    package_id INT REFERENCES packages(id) ON DELETE CASCADE,
    departure_date DATE NOT NULL
);

-- 6. Table: advertisements
CREATE TABLE IF NOT EXISTS advertisements (
    id SERIAL PRIMARY KEY,
    title VARCHAR(150) NOT NULL,
    company_name VARCHAR(150) NOT NULL,
    picture VARCHAR(255) NOT NULL,
    details TEXT
);

-- 7. Table: bookings
CREATE TABLE IF NOT EXISTS bookings (
    id SERIAL PRIMARY KEY,
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    name VARCHAR(150) NOT NULL,
    email VARCHAR(150) NOT NULL,
    phone VARCHAR(30) NOT NULL,
    package_id INT REFERENCES packages(id) ON DELETE RESTRICT,
    package_name VARCHAR(200) NOT NULL,
    price INT NOT NULL,
    quantity INT NOT NULL,
    car_price INT DEFAULT 0,
    total_price INT NOT NULL,
    departure_date DATE NOT NULL,
    arrival_date DATE NOT NULL,
    booking_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    message TEXT,
    status INT DEFAULT 0,       -- 0: Pending, 1: Confirmed, 2: Cancelled
    cancel_by VARCHAR(10),       -- 'u': user, 'a': admin
    signature_url TEXT,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- 8. Table: contacts
CREATE TABLE IF NOT EXISTS contacts (
    id SERIAL PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    email VARCHAR(150) NOT NULL,
    message TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ==========================================================
-- Row Level Security (RLS) Policies
-- Allow full access for admin and public users
-- ==========================================================
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read categories" ON categories;
DROP POLICY IF EXISTS "Allow all categories access" ON categories;
CREATE POLICY "Allow all categories access" ON categories FOR ALL USING (true) WITH CHECK (true);

ALTER TABLE subcategories ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read subcategories" ON subcategories;
DROP POLICY IF EXISTS "Allow all subcategories access" ON subcategories;
CREATE POLICY "Allow all subcategories access" ON subcategories FOR ALL USING (true) WITH CHECK (true);

ALTER TABLE packages ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read packages" ON packages;
DROP POLICY IF EXISTS "Allow all packages access" ON packages;
CREATE POLICY "Allow all packages access" ON packages FOR ALL USING (true) WITH CHECK (true);

ALTER TABLE car_prices ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read car_prices" ON car_prices;
DROP POLICY IF EXISTS "Allow all car_prices access" ON car_prices;
CREATE POLICY "Allow all car_prices access" ON car_prices FOR ALL USING (true) WITH CHECK (true);

ALTER TABLE trip_dates ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read trip_dates" ON trip_dates;
DROP POLICY IF EXISTS "Allow all trip_dates access" ON trip_dates;
CREATE POLICY "Allow all trip_dates access" ON trip_dates FOR ALL USING (true) WITH CHECK (true);

ALTER TABLE advertisements ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read advertisements" ON advertisements;
DROP POLICY IF EXISTS "Allow all advertisements access" ON advertisements;
CREATE POLICY "Allow all advertisements access" ON advertisements FOR ALL USING (true) WITH CHECK (true);

ALTER TABLE bookings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow users to read their bookings" ON bookings;
DROP POLICY IF EXISTS "Allow users to insert bookings" ON bookings;
DROP POLICY IF EXISTS "Allow users to update their bookings" ON bookings;
DROP POLICY IF EXISTS "Allow all bookings access" ON bookings;
CREATE POLICY "Allow all bookings access" ON bookings FOR ALL USING (true) WITH CHECK (true);

ALTER TABLE contacts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow insert contacts" ON contacts;
DROP POLICY IF EXISTS "Allow all contacts access" ON contacts;
CREATE POLICY "Allow all contacts access" ON contacts FOR ALL USING (true) WITH CHECK (true);

-- ==========================================================
-- Insert Existing Categories
-- ==========================================================
INSERT INTO categories (id, name) VALUES
(1, 'Family Tours'),
(2, 'Hiking Tours'),
(3, 'Beach Relax Tours'),
(4, 'Special Event Tours'),
(5, 'Island Tours')
ON CONFLICT (id) DO NOTHING;

-- ==========================================================
-- Insert Existing Subcategories
-- ==========================================================
INSERT INTO subcategories (id, name, category_id, picture, detail) VALUES
(11, 'Family Tours in Kachin State', 1, 'Kachin.jpg', 'Kachin State'),
(12, 'Family Tours in Mon State', 1, 'viber_image_2023-08-06_13-08-55-304.jpg', 'Mon State'),
(13, 'Family Tours in Kayin State', 1, 'AMAZING-CAVE-600-x-400.jpg', 'Kayin State'),
(14, 'Family Tours in Mandalay Region', 1, '5cf4979832089.png', 'Mandalay Region'),
(15, 'Family Tours in Sagaing Region Myanmar', 1, 'kaung-hmu-daw-1600x1199.jpg', 'Sagaing Region'),
(16, 'Hiking Tours in Kayin State', 2, 'Hpa-An-Myanmar-Burma_002.jpg', 'Kayin State'),
(17, 'Hiking Tours in Mon State', 2, 'kyaikhtiyoe (2).jpg', 'Mon State'),
(18, 'Special Event Tours in Shan State', 4, 'myanmar-treasure-resorts.jpg', 'Shan State'),
(19, 'Special Event Tours in Mandalay Region', 4, 'Pyioolwin.jpg', 'Mandalay Region'),
(21, 'Beach Relax Tours in Ayeyarwady Region', 3, 'ngwe saung1.jpg', 'Ayeyarwady Region'),
(22, 'Beach Relax Tours in Rakhine State', 3, 'Ngapali.jpg', 'Rakhine State'),
(24, 'Special Event Tours in Mon State Myanmar', 4, 'Kyaikhtiyoe.jpg', 'Mon State'),
(25, 'Island Tours in Tanintharyi Region', 5, 'Kawthaung.jpg', 'Tanintharyi Region'),
(26, 'Beach Relax Tours in Tanintharyi Region', 3, 'viber_image_2023-08-07_16-07-12-399.jpg', 'Tanintharyi')
ON CONFLICT (id) DO NOTHING;

-- ==========================================================
-- Insert Existing Packages
-- ==========================================================
INSERT INTO packages (id, name, category_id, subcategory_id, price, picture1, picture2, picture3, detail, no_of_days) VALUES
(13, 'Rolling in Hpa_an', 1, 13, 200000, 'AMAZING-CAVE-600-x-400.jpg', 'hpa-an-myanmar.jpg', 'bayin_nyi_cave.jpg', '2 Nights & 3 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, Can select car as you like, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink. Visiting Places: Bayin Nyi Cave, Yathae Pyan Cave, Kaw Gon Cave, Kyauk Kalap, Shwe Yin Myaw, Kyawkataung Cave, Sadan Cave and around Hpa-an.', 3),
(14, 'Bagan_Mount Popa', 1, 14, 300000, 'popa.jpg', 'pxfuel (5).jpg', 'Bagan2.jpg', '3 Nights & 4 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, Can select car as you like, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink, and boat fee. Visiting Places: Dhammangayi Temple, Shwezigon Pagoda, Ananda Temple, Sulamani Temple, Thatbyinnyi Temple, Htilominlo Temple, Lawkananda Temple, Manuha Temple and Mount Popa.', 4),
(15, 'Pagodas in Sagaing', 1, 15, 300000, 'mohnyin.jpg', 'Sagaing-Region_1.jpg', 'pxfuel (2).jpg', '3 Nights & 4 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, Can select car as you like, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink. Visiting Places: Mohnyin ThanBoddhay Pagoda, Maha Bodhi Ta Htaung Standing Buddha, Mingun Pahtodawgyi, Mingun Bell, Kaunghmudaw Pagoda, Mya Thein Tan Pagoda, and Along Taw Kassapa.', 4),
(16, 'Taunggyi Tazaungdaing Hot-air Balloons Festival', 4, 18, 350000, 'BLOG-HERO-Taungy.jpg', 'banner-6365217a20593434bd5e7477-x800.jpg', 'viber_image_2023-08-07_14-59-35-235.jpg', '2 Nights & 3 Days Trip During Next November 2023. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink. Visiting Places: Festival Place, Suramuni Pagoda, Taunggyi Market, Mya Sein Taung Pagoda, Padamyar Cave, and other beautiful places.', 3),
(17, 'National Kandawgyi Gardens Flower Festival', 4, 19, 300000, 'viber_image_2023-08-07_15-08-50-839.jpg', 'viber_image_2023-08-07_15-08-55-968.jpg', 'Pyin Oo Lwin flower festival.jpg', '2 Nights & 3 Days Trip During Next December, 2023. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink. Visiting Places: Chinese Temple, Mahar Annt Htoo Kan Thar Pagoda, Kan Daw Gyi Botanical Garden, Pwal Kaut Waterfall, and Pate Chin Myaung Caved.', 3),
(18, 'Visiting in Mandalay', 1, 14, 300000, 'blogspot 1.jpg', 'depositphotos_83242080-stock-photo-mandalay-palace-at-mandalay-city.jpg', 'silhouette-people-walking-during-sunset-u-bein-bridge-mandalay-myanmar.jpg', '3 Nights & 4 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, Can select car as you like, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink. Visiting Places: Chinese Temple, Mahar Annt Htoo Kan Thar Pagoda, Kan Daw Gyi Botanical Garden, Pwal Kaut Waterfall, Pate Chin Myaung Caved, Mahar Myat Muni Pagoda, Atumashi monastery, Mandalay Hill, U Bein Bridge, and Mae Nu’s Monastery.', 4),
(19, 'Myintkyina_PutaO', 1, 11, 300000, 'putao.jpg', 'Indawgyi Lake.jpg', 'm130213004.jpg', '5 Nights & 6 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, Can select car as you like, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink. Visiting Places: Myit Sone, Inn Daw Gyi Lake, Putao, NatKyun, She Myintsu Pagoda, Kaungmulon Pagoda, Kachin Manau, and Malikha Suspension Bridge.', 6),
(20, 'Pagodas in Mon State', 1, 12, 200000, 'viber_image_2023-08-06_13-08-53-009.jpg', 'viber_image_2023-08-06_13-08-53-765.jpg', 'viber_image_2023-08-08_19-52-17-789.jpg', '3 Nights & 4 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, Can select car as you like, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink, and mountain car fees. Visiting Places: Kyaik- hti- yoe Pagoda, Kyaik Paw Law, Shwe Sar Yan Pagoda, Kyaik Thanlan Pagoda, Win Sein Taw Ya, Kyaik Khami Yae Le Pagoda, Kan Gyi Pagoda, Ko Yin Lay Pagoda, Setse Beach, Mawlamyine – Stand road and other pagodas.', 4),
(21, 'Mount Kyaikhtiyoe', 2, 17, 75000, 'viber_image_2023-08-06_13-08-54-090.jpg', 'viber_image_2023-08-07_15-24-56-462.jpg', 'viber_image_2023-08-07_15-25-20-724.jpg', '1 Nights & 2 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink. Visiting Places: Kyaikhtiyoe Pagoda, Hme Shin Taw Buddha Image, Tantharaye Mahar Bodi Sadi and Godama Buddha Pagoda.', 2),
(22, 'Mount Zinkyaik', 2, 17, 80000, 'viber_image_2023-08-06_13-08-53-818.jpg', 'viber_image_2023-08-07_15-28-08-588.jpg', 'viber_image_2023-08-07_15-28-08-626.jpg', '1 Nights & 2 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink. Visiting Places: Mount ZinKyaik, Mawlamyine – Stand road and other pagodas.', 2),
(25, 'Ngwe Saung Beach', 3, 21, 100000, 'ngwe saung2.jpg', 'ngwe-saung-beach.jpg', 'ngwe saung1.jpg', '1 Nights & 2 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink.', 2),
(26, 'Chaung Thar Beach', 3, 21, 100000, 'chaung thar6.jpg', 'chaung thar2.jpg', 'chaung-thar-beach.jpg', '1 Nights & 2 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink.', 2),
(27, 'Ngapali Beach', 3, 22, 130000, 'ngapli-banner-size.jpg', 'ngapali-beach.jpg', 'Ngapali.jpg', '2 Nights & 3 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink.', 3),
(28, 'Kyaikhtiyoe Pagoda Festival', 4, 24, 150000, 'viber_image_2023-08-06_13-08-54-090.jpg', 'Kyaikhtiyoe.jpg', 'viber_image_2023-08-07_15-24-56-462.jpg', '1 Nights & 2 Days Trip During Next October, 2023. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink, and mountain car fees. Visiting Places: Kyaikhtiyoe Pagoda, Hme Shin Taw Buddha Image, Tantharaye Mahar Bodi Sadi and Godama Buddha Pagoda.', 2),
(29, 'Islands in Myeik', 5, 25, 1500000, 'Island.jpg', 'myeik-islands.jpg', '115-island-1-1-1.jpg', '3 Nights & 4 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, Airline Tickets from Yangon to Myeik Round Trip, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink, car fees, and speed boat fee. Visiting Places: Lampi Island, Macleaod Island, Cock’s Comb Island, Bo Cho Island, Kyu phi lar, Island 115, and visiting around Myeik.', 4),
(30, 'Islands in Kawthaung', 5, 25, 1800000, 'nyaungoophee.jpg', 'viber_image_2023-08-07_15-53-29-908.jpg', 'Smart-Island-800x422.jpg', '3 Nights & 4 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, Airline ticket from Yangon to Kawthaung Round Trip, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink, car fees, and Speed Boat fees. Visiting Places: Naung Oo Phee Island, Boss Island, Island Safari - Archipelago, Saturn Island, Khayinkhwa Island, and visiting around Kawthaung.', 4),
(31, 'Mount Zwegabin', 2, 16, 100000, 'viber_image_2023-08-07_14-36-10-194.jpg', 'zwegabin-mountain-8.jpg', 'viber_image_2023-08-07_14-36-11-902.jpg', '2 Nights & 3 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink.', 3),
(32, 'Maungmagan and Phoe Phoe Kyaut Beach', 3, 26, 300000, 'viber_image_2023-08-07_16-08-12-487.jpg', 'viber_image_2023-08-07_16-07-12-186.jpg', 'phophokyaut.jpg', '3 Nights & 4 Days Trip. Services include: Tour guide, Breakfast & Lunch Set, VIP Air-conditioned Express, Hotel pick up and drop off, Toothpaste, Toothbrush, food & drink. Visiting Places: Maungmagan Beach, Phoe Phoe Kyauk (Grandfather Beach) and rolling around Dawei.', 4)
ON CONFLICT (id) DO NOTHING;

-- ==========================================================
-- Insert Car Prices (Family Tour Vehicle Options)
-- ==========================================================
INSERT INTO car_prices (id, package_id, car1_price, car2_price, car3_price) VALUES
(1, 13, 350000, 700000, 1500000),
(3, 14, 600000, 1500000, 2500000),
(4, 15, 600000, 1200000, 2500000),
(5, 18, 800000, 1500000, 3000000),
(6, 20, 650000, 1200000, 2000000),
(7, 19, 1000000, 1700000, 4000000)
ON CONFLICT (id) DO NOTHING;

-- ==========================================================
-- Insert Trip Dates (Fixed Scheduled Departure Dates)
-- ==========================================================
INSERT INTO trip_dates (id, subcategory_id, package_id, departure_date) VALUES
(9, 19, 17, '2024-12-15'),
(10, 16, 31, '2024-08-23'),
(11, 16, 31, '2024-08-31'),
(12, 17, 21, '2024-08-19'),
(13, 17, 21, '2024-08-30'),
(14, 17, 22, '2024-08-14'),
(15, 17, 22, '2024-08-26'),
(21, 21, 25, '2024-08-18'),
(22, 21, 25, '2024-08-25'),
(24, 21, 26, '2024-08-18'),
(25, 21, 26, '2024-08-25'),
(27, 22, 27, '2024-08-19'),
(28, 22, 27, '2024-08-26'),
(29, 26, 32, '2024-08-26'),
(30, 18, 16, '2024-11-25'),
(32, 24, 28, '2024-10-28'),
(33, 25, 29, '2024-08-25'),
(34, 25, 30, '2024-08-29')
ON CONFLICT (id) DO NOTHING;

-- ==========================================================
-- Insert Advertisements
-- ==========================================================
INSERT INTO advertisements (id, title, company_name, picture, details) VALUES
(11, 'Cocacola Products', 'Cocacola Company Ltd', 'cocacola upd.jpg', 'Cocacola Products'),
(12, 'Alexandre Christie Watch', 'Alexandre Christie Company Ltd', 'ac watch upd.jpg', 'Alexandre Christie Watch'),
(13, 'LV Backbag', 'LV', 'lv backbag upd.jpg', 'LV Backbag'),
(14, 'Oishi Snack', 'Oishi', 'oishi1.jpg', 'Oishi Snack'),
(15, 'Royal-D Energy Drink', 'Royal-D', 'Royal D upd.png', 'Royal-D Energy Drink'),
(16, 'Giordano Umbrella', 'Giordano', 'giordano upd.png', 'Giordano Umbrella'),
(17, 'Adidas Shoe', 'Adidas', 'adidas upd.png', 'Adidas'),
(18, 'Ray Ban Glasses', 'Ray Ban', 'glasses.png', 'Ray Ban Glasses')
ON CONFLICT (id) DO NOTHING;

-- Reset sequence IDs so new inserts work cleanly
SELECT setval('categories_id_seq', (SELECT COALESCE(MAX(id), 1) FROM categories));
SELECT setval('subcategories_id_seq', (SELECT COALESCE(MAX(id), 1) FROM subcategories));
SELECT setval('packages_id_seq', (SELECT COALESCE(MAX(id), 1) FROM packages));
SELECT setval('car_prices_id_seq', (SELECT COALESCE(MAX(id), 1) FROM car_prices));
SELECT setval('trip_dates_id_seq', (SELECT COALESCE(MAX(id), 1) FROM trip_dates));
SELECT setval('advertisements_id_seq', (SELECT COALESCE(MAX(id), 1) FROM advertisements));

-- ==========================================================
-- Storage Buckets Configuration
-- ==========================================================
INSERT INTO storage.buckets (id, name, public) VALUES 
('packages', 'packages', true),
('signatures', 'signatures', true),
('advertisements', 'advertisements', true)
ON CONFLICT (id) DO NOTHING;

-- Policy to allow public read of images
DROP POLICY IF EXISTS "Public Access Packages" ON storage.objects;
CREATE POLICY "Public Access Packages" ON storage.objects FOR SELECT USING (bucket_id = 'packages');

DROP POLICY IF EXISTS "Public Access Signatures" ON storage.objects;
CREATE POLICY "Public Access Signatures" ON storage.objects FOR SELECT USING (bucket_id = 'signatures');

DROP POLICY IF EXISTS "Public Access Ads" ON storage.objects;
CREATE POLICY "Public Access Ads" ON storage.objects FOR SELECT USING (bucket_id = 'advertisements');

-- Policy to allow authenticated and anon signature uploads
DROP POLICY IF EXISTS "Allow signature upload" ON storage.objects;
CREATE POLICY "Allow signature upload" ON storage.objects FOR INSERT WITH CHECK (bucket_id = 'signatures');

-- ==========================================================
-- 9. Automatic Sync of Phone Number to Supabase Auth >> Users
-- Copies phone from raw_user_meta_data into auth.users.phone
-- so it appears in the Supabase Dashboard "Authentication > Users" table.
-- ==========================================================

CREATE OR REPLACE FUNCTION public.sync_auth_user_phone()
RETURNS TRIGGER AS $$
BEGIN
    -- Check if raw_user_meta_data contains a non-empty 'phone'
    IF NEW.raw_user_meta_data IS NOT NULL AND NEW.raw_user_meta_data ? 'phone' THEN
        IF NEW.raw_user_meta_data->>'phone' IS NOT NULL AND TRIM(NEW.raw_user_meta_data->>'phone') <> '' THEN
            NEW.phone := TRIM(NEW.raw_user_meta_data->>'phone');
            -- Mark phone as confirmed if not set, so it displays cleanly without requiring SMS OTP
            IF NEW.phone_confirmed_at IS NULL THEN
                NEW.phone_confirmed_at := NOW();
            END IF;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Drop existing trigger if any
DROP TRIGGER IF EXISTS on_auth_user_sync_phone ON auth.users;

-- Create trigger BEFORE INSERT OR UPDATE on auth.users
CREATE TRIGGER on_auth_user_sync_phone
BEFORE INSERT OR UPDATE OF raw_user_meta_data ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.sync_auth_user_phone();

-- Backfill existing users in auth.users whose phone column is NULL but metadata has phone
UPDATE auth.users
SET 
    phone = TRIM(raw_user_meta_data->>'phone'),
    phone_confirmed_at = COALESCE(phone_confirmed_at, NOW())
WHERE 
    (phone IS NULL OR phone = '') 
    AND raw_user_meta_data IS NOT NULL 
    AND raw_user_meta_data ? 'phone'
    AND TRIM(raw_user_meta_data->>'phone') <> '';

-- ==========================================================
-- 10. Popular Tour Packages Feature
-- Allows Admin to toggle which tour packages appear on the
-- Tourist View Home Screen showcase in real-time.
-- ==========================================================

ALTER TABLE packages ADD COLUMN IF NOT EXISTS is_popular BOOLEAN DEFAULT false;

-- Initial showcase popular packages for Tourist Home Screen
UPDATE packages SET is_popular = true WHERE id IN (13, 14, 16, 21, 25);

-- ==========================================================
-- 11. Admin CRUD & Row Level Security (RLS) Permissions Fix
-- Run this block in Supabase SQL Editor to grant full CRUD
-- permissions for Categories, Subcategories, Packages, and sync sequences.
-- ==========================================================

-- 11.1 Categories: Full CRUD
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read categories" ON categories;
DROP POLICY IF EXISTS "Allow all categories access" ON categories;
CREATE POLICY "Allow all categories access" ON categories FOR ALL USING (true) WITH CHECK (true);

-- 11.2 Subcategories: Full CRUD
ALTER TABLE subcategories ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read subcategories" ON subcategories;
DROP POLICY IF EXISTS "Allow all subcategories access" ON subcategories;
CREATE POLICY "Allow all subcategories access" ON subcategories FOR ALL USING (true) WITH CHECK (true);

-- 11.3 Packages: Full CRUD
ALTER TABLE packages ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read packages" ON packages;
DROP POLICY IF EXISTS "Allow all packages access" ON packages;
CREATE POLICY "Allow all packages access" ON packages FOR ALL USING (true) WITH CHECK (true);

-- 11.4 Car Prices: Full CRUD
ALTER TABLE car_prices ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read car_prices" ON car_prices;
DROP POLICY IF EXISTS "Allow all car_prices access" ON car_prices;
CREATE POLICY "Allow all car_prices access" ON car_prices FOR ALL USING (true) WITH CHECK (true);

-- 11.5 Trip Dates: Full CRUD
ALTER TABLE trip_dates ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read trip_dates" ON trip_dates;
DROP POLICY IF EXISTS "Allow all trip_dates access" ON trip_dates;
CREATE POLICY "Allow all trip_dates access" ON trip_dates FOR ALL USING (true) WITH CHECK (true);

-- 11.6 Advertisements: Full CRUD
ALTER TABLE advertisements ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Public read advertisements" ON advertisements;
DROP POLICY IF EXISTS "Allow all advertisements access" ON advertisements;
CREATE POLICY "Allow all advertisements access" ON advertisements FOR ALL USING (true) WITH CHECK (true);

-- 11.7 Bookings: Full CRUD for Admin & Tourists
ALTER TABLE bookings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow users to read their bookings" ON bookings;
DROP POLICY IF EXISTS "Allow users to insert bookings" ON bookings;
DROP POLICY IF EXISTS "Allow users to update their bookings" ON bookings;
DROP POLICY IF EXISTS "Allow all bookings access" ON bookings;
CREATE POLICY "Allow all bookings access" ON bookings FOR ALL USING (true) WITH CHECK (true);

-- 11.8 Contacts: Full Access
ALTER TABLE contacts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow insert contacts" ON contacts;
DROP POLICY IF EXISTS "Allow all contacts access" ON contacts;
CREATE POLICY "Allow all contacts access" ON contacts FOR ALL USING (true) WITH CHECK (true);

-- 11.9 Sync Primary Key Auto-Increment Sequences
-- Ensures newly inserted categories, subcategories, and packages do not hit duplicate ID errors
SELECT setval(pg_get_serial_sequence('categories', 'id'), COALESCE(MAX(id), 1)) FROM categories;
SELECT setval(pg_get_serial_sequence('subcategories', 'id'), COALESCE(MAX(id), 1)) FROM subcategories;
SELECT setval(pg_get_serial_sequence('packages', 'id'), COALESCE(MAX(id), 1)) FROM packages;
SELECT setval(pg_get_serial_sequence('car_prices', 'id'), COALESCE(MAX(id), 1)) FROM car_prices;
SELECT setval(pg_get_serial_sequence('trip_dates', 'id'), COALESCE(MAX(id), 1)) FROM trip_dates;
SELECT setval(pg_get_serial_sequence('advertisements', 'id'), COALESCE(MAX(id), 1)) FROM advertisements;
SELECT setval(pg_get_serial_sequence('bookings', 'id'), COALESCE(MAX(id), 1)) FROM bookings;
SELECT setval(pg_get_serial_sequence('contacts', 'id'), COALESCE(MAX(id), 1)) FROM contacts;

-- 11.10 Supabase Storage 'packages' Bucket & RLS Policies
-- Enables public read and direct upload/update to the 'packages' storage bucket
INSERT INTO storage.buckets (id, name, public)
VALUES ('packages', 'packages', true)
ON CONFLICT (id) DO UPDATE SET public = true;

-- Storage object policies for 'packages' bucket
DROP POLICY IF EXISTS "Public read packages storage" ON storage.objects;
CREATE POLICY "Public read packages storage" ON storage.objects
FOR SELECT USING (bucket_id = 'packages');

DROP POLICY IF EXISTS "Allow upload to packages storage" ON storage.objects;
CREATE POLICY "Allow upload to packages storage" ON storage.objects
FOR INSERT WITH CHECK (bucket_id = 'packages');

DROP POLICY IF EXISTS "Allow update to packages storage" ON storage.objects;
CREATE POLICY "Allow update to packages storage" ON storage.objects
FOR UPDATE USING (bucket_id = 'packages') WITH CHECK (bucket_id = 'packages');

DROP POLICY IF EXISTS "Allow delete from packages storage" ON storage.objects;
CREATE POLICY "Allow delete from packages storage" ON storage.objects
FOR DELETE USING (bucket_id = 'packages');

-- 11.11 Popular Tour Packages Column Migration
ALTER TABLE packages ADD COLUMN IF NOT EXISTS is_popular BOOLEAN DEFAULT false;

