# Panduan Setup Cloud Demo Supabase (Presentasi Event)

Dokumen ini menjelaskan langkah menyiapkan database cloud demo sementara berbasis **Supabase** agar pembimbing dapat mempresentasikan aplikasi **RSUD Ambulans Monitor** secara mandiri, realistis, dan mendukung sinkronisasi *multi-device* secara *real-time*.

---

## 1. Menyiapkan Project Supabase Gratis

1. Buka [supabase.com](https://supabase.com), masuk atau buat akun gratis (tanpa kartu kredit).
2. Klik **New Project**, beri nama misalnya `rsud-ambulance-demo`, pilih region terdekat (mis. `Singapore`), lalu tunggu hingga project aktif.
3. Buka menu **SQL Editor** → **New query**.
4. Salin seluruh isi file [`supabase/schema_and_seed.sql`](../supabase/schema_and_seed.sql), tempel ke SQL Editor, lalu klik **Run**.
   - Script ini otomatis membuat 5 tabel (`wards`, `users`, `ambulance_units`, `ambulance_requests`, `chat_messages`), mengaktifkan **Supabase Realtime**, dan mengisi data awal demo.
5. Buka **Project Settings** → **API** (atau **Data API**), lalu catat dua nilai berikut:
   - **Project URL** → `https://<project-ref>.supabase.co`
   - **Project API Keys (`anon` / `public`)** → `eyJ...`

> [!TIP]
> **Pengingat Free-Tier:** Project Supabase gratis dapat mengalami *auto-pause* jika tidak ada aktivitas selama > 7 hari. Pastikan membuka dashboard Supabase atau menjalankan aplikasi **H-1 sebelum event** agar database dipastikan aktif.

---

## 2. Menjalankan & Membangun APK (Mode Cloud vs Cadangan Offline)

Salin `.env.example` menjadi `.env` (file `.env` otomatis diabaikan Git), lalu isi nilai `SUPABASE_URL` dan `SUPABASE_ANON_KEY`:

```env
BACKEND_MODE=supabase
SUPABASE_URL=https://your-project-ref.supabase.co
SUPABASE_ANON_KEY=your-supabase-anon-key
```

### A. Menjalankan untuk Uji Coba Lokal
- **Mode Cloud Demo (Supabase):**
  ```bash
  flutter run --dart-define-from-file=.env
  ```
- **Mode Mock Lokal (Offline):**
  ```bash
  flutter run
  ```

### B. Build APK untuk Dibawa Pembimbing ke Event
Disarankan menyiapkan **2 APK** (atau menginstal keduanya jika berbeda package/persiapan cadangan):

1. **APK Utama — Cloud Demo (Terhubung Supabase):**
   ```bash
   flutter build apk --release --dart-define-from-file=.env
   ```
   Atau langsung dengan `--dart-define`:
   ```bash
   flutter build apk --release --dart-define=BACKEND_MODE=supabase --dart-define=SUPABASE_URL=https://your-project-ref.supabase.co --dart-define=SUPABASE_ANON_KEY=your-supabase-anon-key
   ```
   Di layar Login akan muncul badge hijau **`Cloud Demo Terhubung`**.

2. **APK Cadangan — Mock Offline (Untuk Berjaga Jika Wi-Fi Event Mati Total):**
   ```bash
   flutter build apk --release
   ```

---

## 3. Panduan Singkat Pembimbing di Lokasi Event

### Akun Demo Siap Pakai (Sandi Semua Akun: `123456`)
Di layar Login tersedia tombol *quick-fill* untuk mempercepat demo:
- **Perawat:** `perawat_melati` (Ns. Siti Rahmawati — Bangsal Melati)
- **Admin:** `admin_rsud` (Bapak Hendra — Admin Dispatcher)
- **Supir:** `supir_budi` (Budi Santoso) atau `supir_agus`

### Skenario Demo Multi-HP (Real-Time)
Jika pembimbing membawa 2 perangkat (mis. HP 1 sebagai **Perawat** / **Supir** dan HP 2 sebagai **Admin**):
1. **Perawat (HP 1)** membuat permintaan ambulans baru (mis. kategori *Rujukan RS Pusat / VIP*).
2. **Admin (HP 2)** otomatis melihat permintaan baru masuk beserta **Rekomendasi Prioritas & Supir dari AI**, lalu klik **Setujui & Tugaskan**.
3. **Supir (HP 1 / HP 3)** langsung menerima tugas baru, memperbarui status bertahap (`Menuju Penjemputan` → `Dalam Perjalanan` → `Selesai`), membuka **Refer Link Google Maps**, dan melakukan **Chat Koordinasi** secara *real-time* dengan Perawat.

### Cara Reset Data Demo (1 Klik)
Setelah gladi bersih atau setelah dicoba audiens:
1. Masuk sebagai **Admin** (`admin_rsud`).
2. Buka tab **Profil**.
3. Gulir ke kartu **Kontrol Demo Cloud**, tekan **Reset Data Demo ke Kondisi Awal**, lalu konfirmasi.
4. Seluruh pesanan, chat, unit, bangsal, dan akun akan kembali rapi seperti kondisi awal presentasi.
