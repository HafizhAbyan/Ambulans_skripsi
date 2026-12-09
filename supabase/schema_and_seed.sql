-- ============================================================================
-- RSUD Ambulance Monitoring System — Cloud Demo Schema & Seed (Supabase)
-- ============================================================================
-- CATATAN PENTING:
-- 1. Script ini bersifat idempotent (aman dijalankan ulang di Supabase SQL Editor).
-- 2. Seluruh data di bawah adalah 100% DATA FIKTIF untuk keperluan DEMO EVENT
--    (non-produksi), mengikuti prinsip Data Minimization (tanpa NIK/diagnosa klinis).
-- 3. Setelah event selesai, hapus atau pause project Supabase ini.
-- ============================================================================

-- 1. Tabel Master Kamar / Bangsal
CREATE TABLE IF NOT EXISTS public.wards (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  floor TEXT NOT NULL,
  building TEXT NOT NULL
);

-- 2. Tabel Pengguna (Perawat, Admin Dispatcher, Supir)
CREATE TABLE IF NOT EXISTS public.users (
  id TEXT PRIMARY KEY,
  username TEXT NOT NULL UNIQUE,
  password TEXT NOT NULL,
  full_name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('NURSE', 'ADMIN', 'DRIVER')),
  ward_id TEXT REFERENCES public.wards(id) ON DELETE SET NULL,
  is_available BOOLEAN NOT NULL DEFAULT TRUE,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  today_trip_count INTEGER NOT NULL DEFAULT 0
);

-- 3. Tabel Unit Ambulans
CREATE TABLE IF NOT EXISTS public.ambulance_units (
  id TEXT PRIMARY KEY,
  plate_number TEXT NOT NULL UNIQUE,
  vehicle_type TEXT NOT NULL CHECK (vehicle_type IN ('TRANSPORT', 'HEARSE', 'VIP_REFERRAL')),
  status TEXT NOT NULL CHECK (status IN ('AVAILABLE', 'IN_USE', 'MAINTENANCE'))
);

-- 4. Tabel Permintaan & Operasional Ambulans
CREATE TABLE IF NOT EXISTS public.ambulance_requests (
  id TEXT PRIMARY KEY,
  request_code TEXT NOT NULL UNIQUE,
  ward_id TEXT NOT NULL REFERENCES public.wards(id) ON DELETE RESTRICT,
  nurse_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  admin_id TEXT REFERENCES public.users(id) ON DELETE SET NULL,
  driver_id TEXT REFERENCES public.users(id) ON DELETE SET NULL,
  unit_id TEXT REFERENCES public.ambulance_units(id) ON DELETE SET NULL,
  service_category TEXT NOT NULL CHECK (service_category IN ('DISCHARGE', 'DECEASED', 'VIP_REFERRAL', 'SPECIAL')),
  patient_ref_code TEXT NOT NULL,
  destination_address TEXT NOT NULL,
  maps_refer_url TEXT,
  notes TEXT NOT NULL DEFAULT '',
  ai_recommendation JSONB,
  status TEXT NOT NULL CHECK (status IN ('PENDING', 'ASSIGNED', 'ON_PICKUP', 'IN_TRANSIT', 'COMPLETED', 'REJECTED', 'CANCELLED')),
  rejection_reason TEXT,
  completion_notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  assigned_at TIMESTAMPTZ,
  completed_at TIMESTAMPTZ
);

-- 5. Tabel Pesan Chat per Pesanan (Perawat <-> Supir)
CREATE TABLE IF NOT EXISTS public.chat_messages (
  id TEXT PRIMARY KEY,
  request_id TEXT NOT NULL REFERENCES public.ambulance_requests(id) ON DELETE CASCADE,
  sender_id TEXT NOT NULL REFERENCES public.users(id) ON DELETE RESTRICT,
  sender_name TEXT NOT NULL,
  message_text TEXT NOT NULL,
  sent_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Indeks bantu untuk query daftar pesanan dan chat
CREATE INDEX IF NOT EXISTS idx_requests_status ON public.ambulance_requests(status);
CREATE INDEX IF NOT EXISTS idx_requests_ward_id ON public.ambulance_requests(ward_id);
CREATE INDEX IF NOT EXISTS idx_requests_driver_id ON public.ambulance_requests(driver_id);
CREATE INDEX IF NOT EXISTS idx_chat_messages_request_sent ON public.chat_messages(request_id, sent_at);

-- ============================================================================
-- Row Level Security (RLS) — Sandbox Demo Event (Non-Produksi)
-- ============================================================================
-- Kebijakan terbuka di bawah KHUSUS untuk sandbox demo event agar pembimbing
-- dapat berpindah peran (Perawat / Admin / Supir) dari satu atau beberapa HP
-- tanpa proses OAuth/JWT rumit. Pada integrasi produksi RSUD, autentikasi dan
-- otorisasi RBAC ditangani penuh oleh REST API RSUD.

ALTER TABLE public.wards ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ambulance_units ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ambulance_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE
  tbl TEXT;
BEGIN
  FOREACH tbl IN ARRAY ARRAY[
    'wards',
    'users',
    'ambulance_units',
    'ambulance_requests',
    'chat_messages'
  ]
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS "demo_full_access_%I" ON public.%I;', tbl, tbl);
    EXECUTE format(
      'CREATE POLICY "demo_full_access_%I" ON public.%I FOR ALL TO anon, authenticated USING (true) WITH CHECK (true);',
      tbl,
      tbl
    );
  END LOOP;
END
$$;

GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  public.wards,
  public.users,
  public.ambulance_units,
  public.ambulance_requests,
  public.chat_messages
TO anon, authenticated;

-- ============================================================================
-- Publikasi Supabase Realtime (Idempotent)
-- ============================================================================
DO $$
DECLARE
  tbl TEXT;
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
    FOREACH tbl IN ARRAY ARRAY[
      'wards',
      'users',
      'ambulance_units',
      'ambulance_requests',
      'chat_messages'
    ]
    LOOP
      IF NOT EXISTS (
        SELECT 1
        FROM pg_publication_tables
        WHERE pubname = 'supabase_realtime'
          AND schemaname = 'public'
          AND tablename = tbl
      ) THEN
        EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I;', tbl);
      END IF;
    END LOOP;
  END IF;
END
$$;

-- ============================================================================
-- Fungsi Reset Data Demo ke Kondisi Awal Presentasi (1-Klik dari Profil Admin)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.reset_demo_data()
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  current_year TEXT := to_char(NOW(), 'YYYY');
BEGIN
  DELETE FROM public.chat_messages WHERE id IS NOT NULL;
  DELETE FROM public.ambulance_requests WHERE id IS NOT NULL;
  DELETE FROM public.ambulance_units WHERE id IS NOT NULL;
  DELETE FROM public.users WHERE id IS NOT NULL;
  DELETE FROM public.wards WHERE id IS NOT NULL;

  -- Master Kamar / Bangsal
  INSERT INTO public.wards (id, name, floor, building) VALUES
    ('ward-1', 'Bangsal Melati', 'Lt. 2', 'Gedung A'),
    ('ward-2', 'Bangsal Mawar', 'Lt. 3', 'Gedung A'),
    ('ward-3', 'Ruang VIP Anggrek', 'Lt. 4', 'Gedung Utama');

  -- Akun Demo (Sandi default: 123456)
  INSERT INTO public.users (id, username, password, full_name, role, ward_id, is_available, is_active, today_trip_count) VALUES
    ('user-nurse-1', 'perawat_melati', '123456', 'Ns. Siti Rahmawati (Bangsal Melati)', 'NURSE', 'ward-1', TRUE, TRUE, 0),
    ('user-nurse-2', 'perawat_mawar', '123456', 'Ns. Dewi Lestari (Bangsal Mawar)', 'NURSE', 'ward-2', TRUE, TRUE, 0),
    ('user-admin-1', 'admin_rsud', '123456', 'Bapak Hendra (Admin Dispatcher)', 'ADMIN', NULL, TRUE, TRUE, 0),
    ('user-driver-1', 'supir_budi', '123456', 'Budi Santoso', 'DRIVER', NULL, TRUE, TRUE, 1),
    ('user-driver-2', 'supir_agus', '123456', 'Agus Setiawan', 'DRIVER', NULL, TRUE, TRUE, 3);

  -- Unit Ambulans
  INSERT INTO public.ambulance_units (id, plate_number, vehicle_type, status) VALUES
    ('unit-1', 'B 1901 RSU', 'TRANSPORT', 'AVAILABLE'),
    ('unit-2', 'B 1902 RSU', 'HEARSE', 'AVAILABLE'),
    ('unit-3', 'B 1903 RSU', 'VIP_REFERRAL', 'AVAILABLE'),
    ('unit-4', 'B 1904 RSU', 'VIP_REFERRAL', 'IN_USE');

  -- Pesanan Awal (Timestamp relatif agar selalu segar saat hari-H event)
  INSERT INTO public.ambulance_requests (
    id, request_code, ward_id, nurse_id, admin_id, driver_id, unit_id,
    service_category, patient_ref_code, destination_address, maps_refer_url,
    notes, ai_recommendation, status, rejection_reason, completion_notes,
    created_at, assigned_at, completed_at
  ) VALUES
    (
      'req-1',
      format('AMB-%s-001', current_year),
      'ward-1',
      'user-nurse-1',
      NULL,
      NULL,
      NULL,
      'DISCHARGE',
      'RM-2026-0412',
      'Jl. Merdeka No. 45, Kec. Sukamaju',
      'https://maps.google.com/?q=Jl.+Merdeka+No.+45',
      'Pasien pemulangan rawat inap, membutuhkan bantuan brankar.',
      jsonb_build_object(
        'priority_level', 'MEDIUM',
        'recommended_vehicle_type', 'TRANSPORT',
        'recommended_driver_id', 'user-driver-1',
        'recommended_unit_id', 'unit-1',
        'reason', 'Kategori "Pemulangan Rawat Inap" dipetakan ke Prioritas Sedang dengan unit Ambulans Transport. Supir Budi Santoso direkomendasikan karena status siap dengan beban terendah hari ini (1 trip).'
      ),
      'PENDING',
      NULL,
      NULL,
      NOW() - INTERVAL '20 minutes',
      NULL,
      NULL
    ),
    (
      'req-2',
      format('AMB-%s-002', current_year),
      'ward-1',
      'user-nurse-1',
      'user-admin-1',
      'user-driver-1',
      'unit-4',
      'VIP_REFERRAL',
      'RM-2026-0398',
      'RSUPN Dr. Cipto Mangunkusumo, Jakarta Pusat',
      'https://maps.google.com/?q=RSUPN+Dr.+Cipto+Mangunkusumo',
      'Rujukan VIP membutuhkan oksigen portabel dan brankar.',
      jsonb_build_object(
        'priority_level', 'HIGH',
        'recommended_vehicle_type', 'VIP_REFERRAL',
        'recommended_driver_id', 'user-driver-1',
        'recommended_unit_id', 'unit-4',
        'reason', 'Kategori "Rujukan RS Pusat / VIP" dipetakan ke Prioritas Tinggi dengan unit Ambulans Rujukan / VIP.'
      ),
      'ON_PICKUP',
      NULL,
      NULL,
      NOW() - INTERVAL '45 minutes',
      NOW() - INTERVAL '30 minutes',
      NULL
    ),
    (
      'req-3',
      format('AMB-%s-003', current_year),
      'ward-1',
      'user-nurse-1',
      'user-admin-1',
      'user-driver-2',
      'unit-2',
      'DECEASED',
      'RM-2026-0381',
      'Jl. Kenanga No. 12, Kel. Harapan Jaya',
      NULL,
      'Pemulangan jenazah didampingi pihak keluarga.',
      NULL,
      'COMPLETED',
      NULL,
      'Jenazah telah diterima pihak keluarga di alamat tujuan dengan baik.',
      NOW() - INTERVAL '5 hours',
      NOW() - INTERVAL '4 hours 45 minutes',
      NOW() - INTERVAL '3 hours 10 minutes'
    ),
    (
      'req-4',
      format('AMB-%s-004', current_year),
      'ward-1',
      'user-nurse-1',
      'user-admin-1',
      NULL,
      NULL,
      'SPECIAL',
      'RM-2026-0375',
      'Klinik Hemodialisa Harapan, Jl. Sudirman No. 88',
      NULL,
      'Pengantaran pasien kontrol rutin.',
      NULL,
      'REJECTED',
      'Seluruh unit ambulans sedang dalam penugasan rujukan darurat; mohon ajukan ulang pada sesi berikutnya.',
      NULL,
      NOW() - INTERVAL '8 hours',
      NULL,
      NULL
    );

  -- Pesan Chat Awal
  INSERT INTO public.chat_messages (id, request_id, sender_id, sender_name, message_text, sent_at) VALUES
    (
      'msg-1',
      'req-2',
      'user-driver-1',
      'Budi Santoso',
      'Selamat siang Ns. Siti, saya sudah menuju lobi Gedung A untuk penjemputan pasien RM-2026-0398.',
      NOW() - INTERVAL '25 minutes'
    ),
    (
      'msg-2',
      'req-2',
      'user-nurse-1',
      'Ns. Siti Rahmawati (Bangsal Melati)',
      'Baik Pak Budi, pasien sudah siap di ruang tunggu Bangsal Melati Lt. 2 dengan oksigen portabel.',
      NOW() - INTERVAL '22 minutes'
    ),
    (
      'msg-3',
      'req-3',
      'user-driver-2',
      'Agus Setiawan',
      'Unit jenazah B 1902 RSU sudah tiba di alamat tujuan bersama keluarga.',
      NOW() - INTERVAL '3 hours 20 minutes'
    ),
    (
      'msg-4',
      'req-3',
      'user-nurse-1',
      'Ns. Siti Rahmawati (Bangsal Melati)',
      'Terima kasih banyak Pak Agus atas bantuannya.',
      NOW() - INTERVAL '3 hours 15 minutes'
    );
END
$$;

GRANT EXECUTE ON FUNCTION public.reset_demo_data() TO anon, authenticated;

-- Jalankan pengisian awal saat script dieksekusi
SELECT public.reset_demo_data();
