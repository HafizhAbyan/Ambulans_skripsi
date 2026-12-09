# Daftar Uji Black-Box & Automated Test (Bahan Bab 4 Skripsi)

Dokumen ini merangkum daftar pengujian otomatis (*unit/widget test*) dan daftar uji **Black-Box** per peran pengguna untuk kebutuhan verifikasi aplikasi serta penyusunan tabel pengujian pada Bab 4 skripsi.

---

## 1. Ringkasan Pengujian Otomatis (`flutter test`)

| Berkas Test | Cakupan Pengujian | Status Saat Baseline (`v0.1.0`) |
| :--- | :--- | :--- |
| `test/widget_test.dart` | Tampilan halaman login, auto-routing role Admin, dan pengujian dasar `RuleBasedAiDispatchService` | Tersedia |
| `test/nurse_feature_test.dart` | `MockRequestRepository` (pembuatan request + kode urut + AI triage, filter `wardId`, pembatalan `PENDING`), `MockChatRepository` (kirim/ambil pesan aktif & tolak pesan saat arsip), `AuthProvider` (validasi & ubah kata sandi), serta widget flow modul Perawat | Tersedia |
| `test/admin_feature_test.dart` | `MockRequestRepository` admin (`assignRequest`, `rejectRequest`, `refreshAiRecommendation`), `MockAdminRepository` (CRUD User, Kamar/Bangsal, Unit Ambulans beserta validasi integritas), serta widget flow Admin | Tersedia |
| `test/driver_feature_test.dart` | Pengujian alur tugas Supir (`ASSIGNED` → `ON_PICKUP` → `IN_TRANSIT` → `COMPLETED`), refer link Maps, dan toggle ketersediaan | Direncanakan *(fase modul Supir)* |

---

## 2. Daftar Uji Black-Box per Modul

### A. Autentikasi & Profil (`AUTH`)

| ID Uji | Skenario Pengujian | Data Masukan | Hasil yang Diharapkan | Status |
| :--- | :--- | :--- | :--- | :--- |
| `AUTH-01` | Login akun Perawat valid | `perawat_melati` / `123456` | Masuk ke `NurseHomeScreen` sesuai `ward-1` | [ ] |
| `AUTH-02` | Login akun Admin valid | `admin_rsud` / `123456` | Masuk ke `AdminHomeScreen` | [ ] |
| `AUTH-03` | Login dengan kata sandi salah | `admin_rsud` / `salah123` | Login ditolak dan pesan error tampil | [ ] |
| `AUTH-04` | Ubah kata sandi di tab Profil | Password lama benar, password baru `>= 6` karakter | Kata sandi terbarui; login ulang menggunakan password baru berhasil | [ ] |
| `AUTH-05` | Logout dari aplikasi | Tekan tombol Keluar | Sesi dihapus dan kembali ke `LoginScreen` | [ ] |

### B. Modul Perawat (`NURSE`)

| ID Uji | Skenario Pengujian | Data Masukan | Hasil yang Diharapkan | Status |
| :--- | :--- | :--- | :--- | :--- |
| `NURSE-01` | Melihat ringkasan dashboard bangsal | Login sebagai `perawat_melati` | Tampil statistik & daftar pesanan khusus Bangsal Melati | [ ] |
| `NURSE-02` | Membuat request ambulans baru | Kategori, `patientRefCode`, alamat tujuan, catatan | Request tersimpan dengan status `PENDING` & kode `AMB-YYYY-XXX` | [ ] |
| `NURSE-03` | Validasi form buat request kosong | Field wajib dikosongkan | Form menolak submit dan menampilkan pesan validasi | [ ] |
| `NURSE-04` | Filter riwayat pesanan perawat | Pilih chip/sheet filter status (mis. `COMPLETED`) | Daftar hanya menampilkan pesanan sesuai status terpilih | [ ] |
| `NURSE-05` | Membatalkan pesanan berstatus `PENDING` | Buka detail request `PENDING` → Batalkan | Status berubah menjadi `CANCELLED` | [ ] |
| `NURSE-06` | Cek pembatalan pada status non-`PENDING` | Buka detail request `ON_PICKUP` | Tombol batalkan tidak tersedia / aksi ditolak | [ ] |
| `NURSE-07` | Mengakses daftar chat pesanan | Buka tab Chat Perawat | Menampilkan thread chat pesanan aktif & arsip | [ ] |

### C. Modul Admin Dispatcher & Rekomendasi AI (`ADMIN`)

| ID Uji | Skenario Pengujian | Data Masukan | Hasil yang Diharapkan | Status |
| :--- | :--- | :--- | :--- | :--- |
| `ADMIN-01` | Melihat dashboard & grafik operasional | Login sebagai `admin_rsud` | Ringkasan total aktif, pending, unit tersedia, dan grafik tampil | [ ] |
| `ADMIN-02` | Melihat rekomendasi AI pada detail request | Buka detail request `PENDING` | Panel AI menampilkan label prioritas, rekomendasi unit/supir, dan alasan | [ ] |
| `ADMIN-03` | Menugaskan Supir & Unit (`ASSIGNED`) | Pilih supir siap + unit tersedia → Tugaskan | Status menjadi `ASSIGNED`, unit menjadi `IN_USE`, trip supir bertambah 1 | [ ] |
| `ADMIN-04` | Menolak request tanpa alasan | Klik Tolak dengan field alasan kosong | Aksi ditolak oleh validasi form/repository | [ ] |
| `ADMIN-05` | Menolak request dengan alasan valid | Isi alasan penolakan → Tolak | Status menjadi `REJECTED` dan alasan tersimpan | [ ] |
| `ADMIN-06` | CRUD Master Kamar/Bangsal | Tambah, ubah, dan hapus bangsal uji | Data tersimpan; hapus bangsal yang punya perawat aktif/operasi ditolak | [ ] |
| `ADMIN-07` | CRUD Master Unit Ambulans | Tambah, ubah status, dan hapus unit | Pelat duplikat & hapus unit `IN_USE` ditolak | [ ] |
| `ADMIN-08` | CRUD Master Pengguna | Tambah perawat/supir, edit, hapus | Username duplikat & hapus akun diri sendiri/operasi aktif ditolak | [ ] |

### D. Fitur Chat Perawat ↔ Supir (`CHAT`)

| ID Uji | Skenario Pengujian | Data Masukan | Hasil yang Diharapkan | Status |
| :--- | :--- | :--- | :--- | :--- |
| `CHAT-01` | Kirim pesan pada status aktif | Pesan teks pada request `ON_PICKUP` / `ASSIGNED` | Pesan langsung tampil di ruang chat dan tersimpan di repository | [ ] |
| `CHAT-02` | Kirim pesan kosong / spasi saja | Input `"   "` | Pesan tidak dikirim (validasi / ditolak) | [ ] |
| `CHAT-03` | Membuka chat pada pesanan arsip | Buka chat request berstatus `COMPLETED` | Riwayat chat tetap terbaca, input kirim dinonaktifkan (*read-only*) | [ ] |

### E. Modul Supir (`DRIVER`) — *Target Fase Pengembangan Berikutnya*

| ID Uji | Skenario Pengujian | Data Masukan | Hasil yang Diharapkan | Status |
| :--- | :--- | :--- | :--- | :--- |
| `DRIVER-01` | Login akun Supir (`supir_budi`) | `supir_budi` / `123456` | Masuk ke dashboard Supir dengan daftar tugas miliknya | [ ] |
| `DRIVER-02` | Update status `ASSIGNED` → `ON_PICKUP` | Tekan aksi mulai penjemputan | Status pesanan berubah menjadi `ON_PICKUP` | [ ] |
| `DRIVER-03` | Update status `ON_PICKUP` → `IN_TRANSIT` | Tekan aksi pasien dijemput | Status pesanan berubah menjadi `IN_TRANSIT` | [ ] |
| `DRIVER-04` | Selesaikan tugas + catatan selesai | Isi catatan → Selesaikan (`COMPLETED`) | Status `COMPLETED`, `completedAt` terisi, unit kembali `AVAILABLE`, chat menjadi arsip | [ ] |
| `DRIVER-05` | Membuka Refer Link Navigasi | Klik tombol Buka Peta / Google Maps | Aplikasi peta eksternal terbuka mengarah ke tujuan/link request | [ ] |
| `DRIVER-06` | Toggle status ketersediaan supir | Ubah switch Siap / Tidak Bertugas | Status `isAvailable` terbarui dan memengaruhi pemilihan Admin/AI | [ ] |

---

## 3. Log Verifikasi Perangkat / Emulator Android

| Tanggal | Perangkat / AVD | Versi Android | Mode Build | Hasil (`flutter analyze` / `flutter test` / Manual) | Catatan |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `2026-12-09` | *(Isi setelah uji emulator `lancar` / HP fisik)* | - | Debug | - | Baseline `v0.1.0-baseline` |
