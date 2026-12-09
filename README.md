# RSUD Ambulance Monitoring System (`rsud_ambulance_app`)

Aplikasi internal berbasis **Flutter / Dart** (target Android) untuk digitalisasi pemesanan, penugasan, dan pemantauan pengoperasian ambulans di lingkungan **Rumah Sakit Umum Daerah (RSUD)** sebagai bagian dari tugas akhir / skripsi Ilmu Komputer.

---

## Ringkasan Status Implementasi (`v0.1.0-baseline`)

Seluruh modul inti di bawah ini saat ini berjalan di atas `MockDataSource` in-memory dengan kontrak repository yang disiapkan untuk migrasi ke REST API RSUD:

### Sudah Diimplementasikan
- **Autentikasi & RBAC:** Login tanpa registrasi mandiri, auto-routing sesuai role (`nurse`, `admin`, `driver`), serta manajemen profil & ubah kata sandi (`ProfileTabView`, `AuthProvider`).
- **Modul Perawat (`nurse`):** Dashboard kamar/bangsal & grafik statistik, formulir buat request ambulans, riwayat pesanan + filter status, detail pesanan + pembatalan saat status `PENDING`, serta daftar chat per pesanan.
- **Modul Admin Dispatcher (`admin`):** Dashboard operasional + grafik ringkasan, monitoring seluruh operasi, detail request dengan rekomendasi AI (*human-in-the-loop*), verifikasi & penugasan Supir + Unit Ambulans (`ASSIGNED`), penolakan dengan alasan (`REJECTED`), serta Master Data CRUD (**Pengguna**, **Kamar/Bangsal**, **Unit Ambulans**) dengan validasi integritas.
- **Chat Perawat ↔ Supir (`chat`):** Ruang percakapan per `requestId` yang aktif pada status `ASSIGNED`, `ON_PICKUP`, dan `IN_TRANSIT`, lalu otomatis menjadi arsip *read-only* saat pesanan berstatus terminal (`COMPLETED`, `REJECTED`, `CANCELLED`).
- **Mesin Rekomendasi AI (`AiDispatchService`):** Implementasi awal `RuleBasedAiDispatchService` yang memetakan prioritas (`HIGH` / `MEDIUM` / `NORMAL`), tipe kendaraan, serta memilih supir aktif dengan beban trip harian terendah.

### Tahap Pengembangan Berikutnya
- **Modul Supir (`driver`):** Saat ini masih berupa kerangka (`DriverHomeScreen` di `lib/features/driver/driver_home_screen.dart`). Akan dilengkapi dengan daftar tugas aktif, pembaruan status step-by-step (`ASSIGNED` → `ON_PICKUP` → `IN_TRANSIT` → `COMPLETED`), tombol **Refer Link Navigasi** Google Maps (`url_launcher`), catatan penyelesaian, toggle ketersediaan, serta chat dengan perawat.
- **Integrasi Backend (`RemoteDataSource`):** Menyambungkan kontrak repository ke REST API RSUD (dan opsi integrasi Gemini API / model evaluasi pada `AiDispatchService`).
- **Evaluasi & Pengujian Bab 4:** Pengisian skenario uji akurasi AI dan uji *Black-Box* lintas role.

---

## Arsitektur & Struktur Folder

Menggunakan pendekatan **Feature-first + Repository Pattern** dengan state management `provider` (`ChangeNotifier`):

```text
lib/
├── core/
│   ├── constants/        # Enum role, status pesanan, kategori layanan, prioritas AI
│   ├── theme/            # Tema aplikasi RSUD & gaya badge status
│   └── utils/            # Formatter tanggal & launcher Google Maps (url_launcher)
├── data/
│   ├── datasources/      # mock_data_source.dart (siap didampingi remote_data_source.dart)
│   ├── models/           # AppUser, Ward, AmbulanceUnit, AmbulanceRequest, ChatMessage, AiDispatchRecommendation
│   ├── repositories/     # Kontrak & implementasi Mock (Request, Chat, Admin)
│   └── services/         # AiDispatchService & RuleBasedAiDispatchService
├── features/
│   ├── auth/             # Login & AuthProvider
│   ├── nurse/            # Dashboard, buat request, detail, riwayat, chat list
│   ├── admin/            # Dashboard, operasional, detail + AI assign, master data CRUD
│   ├── driver/           # Placeholder dashboard supir (tahap pengembangan berikutnya)
│   ├── chat/             # Layar percakapan per pesanan
│   └── profile/          # Profil pengguna & ubah kata sandi
└── main.dart
```

---

## Privasi Data (Data Minimization)

Sesuai kebijakan minimisasi data kesehatan, aplikasi **tidak** menyimpan NIK, foto KTP, maupun diagnosa klinis rinci. Data pasien direpresentasikan menggunakan kode referensi singkat (`patientRefCode` / No. RM), `wardId` (kamar/bangsal asal), kategori layanan, serta alamat tujuan dan *refer link* Google Maps.

---

## Prasyarat & Cara Menjalankan

- **Dart SDK:** `^3.13.7` (mengikuti `pubspec.yaml`)
- **Flutter SDK** & **Android SDK** (target emulator/perangkat Android)

```bash
# 1. Pasang dependensi
flutter pub get

# 2. Jalankan analisis statis
flutter analyze

# 3. Jalankan seluruh unit & widget test
flutter test

# 4. Jalankan aplikasi di emulator/perangkat Android
flutter run
```

---

## Akun Demo (Mock Data)

Data akun awal didefinisikan di `lib/data/datasources/mock_data_source.dart`:

| Role | Username | Kata Sandi | Nama Tampilan | Keterangan |
| :--- | :--- | :--- | :--- | :--- |
| **Perawat** | `perawat_melati` | `123456` | Ns. Siti Rahmawati (Bangsal Melati) | Terikat ke `ward-1` (Bangsal Melati) |
| **Admin Dispatcher** | `admin_rsud` | `123456` | Bapak Hendra (Admin Dispatcher) | Akses penuh monitoring, assign/reject, & CRUD master |
| **Supir Ambulans** | `supir_budi` | `123456` | Budi Santoso | Status siap (`isAvailable: true`), 1 trip hari ini |
| **Supir Ambulans** | `supir_agus` | `123456` | Agus Setiawan | Status siap (`isAvailable: true`), 3 trip hari ini |

---

## Indeks Dokumentasi

- [Analisis & Rancangan Sistem (Bab 3 & Diagram PlantUML)](docs/analisis_dan_rancangan_sistem.md)
- [Kontrak REST API RSUD](docs/api_contract.md)
- [Evaluasi AI Dispatch Service (Bab 4)](docs/ai_evaluation.md)
- [Daftar Uji Black-Box & Automated Test (Bab 4)](docs/testing_checklist.md)
- [Catatan Perubahan (Changelog)](CHANGELOG.md)
- [Panduan Proyek & Konvensi (`AGENTS.md`)](AGENTS.md)

---

## Alur Git & Konvensi Proyek

- **Branching (GitHub Flow):**
  - `main`: branch stabil (`flutter analyze` bersih dan seluruh `flutter test` lulus).
  - Branch fitur/perbaikan: `feat/driver-module`, `feat/remote-api`, `feat/ai-gemini-integration`, `fix/...`, `docs/...`.
- **Conventional Commits:** `<type>(<scope>): <deskripsi singkat>` (contoh: `feat(driver): tambah update status penugasan dan refer link maps`).
- **Semantic Tags (Milestone Skripsi):**
  - `v0.1.0-baseline` — Kondisi baseline awal (Auth, Nurse, Admin, Chat, Profile pada Mock).
  - `v0.2.0-mvp-mock` — Seluruh fitur semua role lengkap di mode Mock (termasuk modul Supir).
  - `v0.3.0-ai-eval` — Versi terkunci untuk pengambilan data evaluasi AI Bab 4.
  - `v1.0.0-sidang` — Versi final demo sidang / integrasi backend.
