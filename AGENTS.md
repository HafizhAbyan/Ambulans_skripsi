# RSUD Ambulance Monitoring System — Project Guide (`AGENTS.md`)

> File ini dibaca otomatis oleh Antigravity di setiap sesi baru pada workspace ini agar konteks proyek selalu terjaga tanpa perlu menjelaskan ulang.

## 1. Ringkasan Proyek
- **Konteks:** Skripsi Mahasiswa Ilmu Komputer — Sistem Internal Monitoring Pengoperasian Ambulans untuk Rumah Sakit Umum Daerah (RSUD).
- **Platform:** Android (Flutter / Dart).
- **Tujuan:** Digitalisasi layanan pemesanan, penugasan, dan pemantauan pengoperasian ambulans internal RSUD.
- **Dokumentasi Lengkap:** Lihat `docs/analisis_dan_rancangan_sistem.md` (berisi analisis kebutuhan, ERD, State Machine, kontrak Mock REST API, dan kode PlantUML).

## 2. Peran Pengguna (RBAC) & Aturan Bisnis
- **Tidak ada registrasi mandiri.** Semua akun dibuat/dikelola oleh Admin RSUD; aplikasi langsung masuk ke layar Login lalu auto-routing sesuai role.
- **Perawat (`nurse`):** Terikat pada entitas **Kamar/Bangsal (`wardId`)**. Berperan sebagai pemohon layanan ambulans untuk pasien rawat inap / pemulangan jenazah / rujukan RS pusat (VIP) / kondisi khusus. Dapat memantau status, membatalkan saat `PENDING`, dan chat dengan supir setelah ditugaskan.
- **Admin (`admin`):** Bertindak sebagai dispatcher RSUD. Menerima request, melihat rekomendasi AI, menyetujui & menugaskan **Supir + Unit Ambulans**, menolak dengan alasan, memantau seluruh operasi, dan melakukan CRUD master data (User, Kamar/Bangsal, Unit Ambulans).
- **Supir (`driver`):** Eksekutor lapangan. Menerima penugasan, memperbarui status step-by-step (`ASSIGNED` -> `ON_PICKUP` -> `IN_TRANSIT` -> `COMPLETED`), membuka **Refer Link Navigasi** (Google Maps eksternal via `url_launcher`), mengisi catatan selesai, dan chat dengan perawat terkait pesanan.

## 3. Fitur AI Pelengkap (Syarat Skripsi)
- **AI Prioritas & Rekomendasi Penugasan (untuk Admin):**
  - Input: detail request ambulans (kategori layanan, catatan kondisi, tujuan) + daftar supir & unit ambulans yang tersedia (termasuk jumlah trip harian supir).
  - Output: label prioritas (`HIGH` / `MEDIUM` / `NORMAL`), rekomendasi tipe unit (`TRANSPORT` / `HEARSE` / `VIP_REFERRAL`), rekomendasi supir terbaik, dan alasan singkat.
  - Prinsip **Human-in-the-loop**: AI hanya memberi rekomendasi; keputusan penugasan akhir tetap di tangan Admin.
  - Desain modular melalui interface `AiDispatchService` agar mudah diuji/dievaluasi akurasinya untuk Bab 4 skripsi (mendukung implementasi berbasis rule/ML lokal maupun integrasi Gemini API).

## 4. Privasi Data Pasien (Data Minimization)
- Jangan menyimpan data sensitif rekam medis (NIK lengkap, diagnosa klinis rinci, foto KTP) di aplikasi ini.
- Gunakan **kode referensi pasien / No. RM singkat**, **ID Kamar/Bangsal**, **kategori layanan**, dan **tujuan/refer link peta**.

## 5. Stack & Arsitektur Teknis
- **State Management:** `provider` (`ChangeNotifier`).
- **Arsitektur:** *Feature-first* + *Repository Pattern*:
  - `lib/core/` — konstanta, enum, tema RSUD, utilitas (`url_launcher`, formatter).
  - `lib/data/models/` — model data (`User`, `Ward`, `AmbulanceUnit`, `AmbulanceRequest`, `ChatMessage`, `AiDispatchRecommendation`).
  - `lib/data/datasources/` — `MockDataSource` saat ini; nanti saat REST API RSUD siap, cukup tambahkan `RemoteDataSource` tanpa mengubah UI/business logic.
  - `lib/data/repositories/` — kontrak & implementasi repository (`AuthRepository`, `RequestRepository`, `ChatRepository`, `AdminRepository`, `AiDispatchService`).
  - `lib/features/` — `auth`, `nurse`, `admin`, `driver`, `chat`.
- **Navigasi Peta:** Tidak membuat map/routing internal; gunakan *refer link* eksternal ke Google Maps lewat `url_launcher`.
- **Ekstensi Masa Depan:** Simpan timestamp (`createdAt`, `assignedAt`, `completedAt`) dan `driverId` pada setiap request untuk mendukung potensi fitur kredit/insentif kinerja supir di masa depan.

## 6. Konvensi Pengembangan
- **Standar Desain UI/UX Proyek:** Standar desain modern proyek (*Soft Bento & Light Clean*, pola navigasi 4-tab, filter 1 baris + bottom sheet, FAB ala WhatsApp) terdokumentasi di skill `.agents/skills/rsud-ui-design-system/SKILL.md` dan wajib diikuti untuk seluruh role.
- **Bahasa UI:** Bahasa Indonesia yang jelas, ringkas, dan formal untuk operasional rumah sakit.
- **Bahasa Kode:** Bahasa Inggris untuk nama class, method, variabel, enum, dan komentar teknis; ikuti `flutter_lints`.
- **Pengembangan Bertahap:** Kerjakan satu fitur per sesi; jalankan `flutter analyze` dan `flutter test` setiap selesai menyelesaikan perubahan.
- **Pengingat Sesi & Model (Preferensi User):** Di akhir setiap tahap/fitur yang selesai, selalu ingatkan user kapan waktu yang tepat untuk berpindah ke *New Conversation* (sesi baru) dan berikan rekomendasi model sesuai hierarki model di akun Google AI Pro user: `Hydrogen` (ringan/cepat, pengganti kelas Flash — cocok untuk UI terstruktur & revisi ringan agar hemat kuota), `Neon` (seimbang untuk coding multi-file & debugging harian), `Carbon` (penalaran paling mendalam untuk arsitektur/masalah paling kompleks), `Orchestrator` (memadukan planner & eksekutor otomatis, mis. Neon + Hydrogen), serta `Sonnet 5.5` / `Opus 5.5` bila dibutuhkan.
- **Catatan Environment Windows:** SDK Flutter berada di `C:\setup\flutter` dan Android SDK di `C:\setup\Android\sdk` (AVD tersedia: `lancar`).
  - **Eksekusi CLI Flutter/Dart (Wajib Luar Sandbox):** Seluruh perintah `flutter` dan `dart` (`flutter analyze`, `flutter test`, `flutter pub get`, `flutter build`, dll.) **WAJIB langsung dijalankan di luar sandbox (`BypassSandbox: true`)** tanpa mencoba di dalam sandbox terlebih dahulu. Di dalam sandbox Windows, `C:\setup\flutter\bin\internal\shared.bat` terjebak *infinite loop* diam-diam (`2>NUL` + `GOTO acquire_lock`) saat mencoba mengunci `C:\setup\flutter\bin\cache\flutter.bat.lock`, serta tidak memiliki izin baca ke paket SDK di luar workspace. Jalankan perintah secara terpisah/bersih (mis. `flutter analyze` atau `flutter test` tanpa chaining kompleks) agar fitur *Always Allow* berbasis prefix dapat berfungsi dengan baik.
