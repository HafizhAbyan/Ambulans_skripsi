# Changelog

Seluruh perubahan penting pada proyek **RSUD Ambulance Monitoring System** dicatat dalam berkas ini. Format mengacu pada [Keep a Changelog](https://keepachangelog.com/id-ID/1.1.0/) dan penanda versi mengikuti skema milestone skripsi.

## [Unreleased]

### Direncanakan
- **Modul Supir (`driver`):** Daftar tugas aktif & riwayat, pembaruan status step-by-step (`ASSIGNED` -> `ON_PICKUP` -> `IN_TRANSIT` -> `COMPLETED`), tombol **Refer Link Navigasi** Google Maps (`url_launcher`), catatan penyelesaian tugas, toggle ketersediaan supir, dan chat dengan perawat.
- **Integrasi Backend (`RemoteDataSource`):** Implementasi koneksi REST API RSUD pada layer repository tanpa mengubah UI/provider.
- **Evaluasi Skripsi Bab 4:** Pengisian hasil pengujian skenario AI di `docs/ai_evaluation.md` serta uji Black-Box di `docs/testing_checklist.md`.

## [0.1.0-baseline] - 2026-12-09

### Ditambahkan
- **Autentikasi & RBAC:** Halaman login tanpa registrasi mandiri, auto-routing berbasis role (`nurse`, `admin`, `driver`), serta tab profil dan ubah kata sandi (`AuthProvider`, `LoginScreen`, `ProfileTabView`).
- **Modul Perawat (`nurse`):** Dashboard bangsal beserta kartu statistik, formulir pembuatan request ambulans baru, daftar riwayat dengan filter status, detail request beserta aksi pembatalan saat `PENDING`, dan daftar chat per pesanan.
- **Modul Admin Dispatcher (`admin`):** Dashboard operasional dan grafik statistik, monitoring seluruh operasi, detail request dengan panel rekomendasi AI (*human-in-the-loop*), verifikasi & penugasan Supir + Unit Ambulans (`ASSIGNED`), penolakan dengan alasan wajib (`REJECTED`), serta CRUD Master Data (Pengguna, Kamar/Bangsal, Unit Ambulans) dengan validasi integritas.
- **Fitur Chat Perawat ↔ Supir (`chat`):** Ruang percakapan per `requestId` yang aktif pada status `ASSIGNED`, `ON_PICKUP`, dan `IN_TRANSIT`, serta menjadi arsip *read-only* ketika status terminal (`COMPLETED`, `REJECTED`, `CANCELLED`).
- **Mesin Rekomendasi AI (`RuleBasedAiDispatchService`):** Pemetaan prioritas (`HIGH` / `MEDIUM` / `NORMAL`), rekomendasi tipe unit ambulans, serta pemilihan supir aktif/siap dengan jumlah trip harian terendah.
- **Modul Supir (`driver`):** Kerangka awal `DriverHomeScreen` sebagai titik masuk role supir.
- **Pengujian Otomatis:** Suite test pada `test/widget_test.dart`, `test/nurse_feature_test.dart`, dan `test/admin_feature_test.dart`.
- **Dokumentasi & Baseline Git:** Pembaruan `.gitignore`, penulisan `README.md`, `CHANGELOG.md`, `docs/api_contract.md`, `docs/ai_evaluation.md`, dan `docs/testing_checklist.md`.
