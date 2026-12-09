---
name: rsud-ui-design-system
description: >-
  Project UI/UX design system and layout conventions for the RSUD Ambulance
  Monitoring Flutter app. Load and follow this skill whenever designing,
  creating, or refining any Flutter screen, tab, card, filter bar, modal
  bottom sheet, or navigation shell across Nurse, Admin, Driver, Chat, and
  Profile features.
---

# RSUD Ambulance App — UI Design System (`Soft Bento & Light Clean`)

Standar ini menjaga tampilan seluruh role (**Perawat**, **Admin Dispatcher**, **Supir**) tetap modern, konsisten, ramah pengguna, dan tidak kaku.

---

## 1. Visual Language & Color Tokens
- **Canvas Background:** `#F5F7FA` (`AppTheme.surfaceBackground`), memberi kontras lembut terhadap kartu putih.
- **Light Clean AppBar:** Semua halaman menggunakan `AppBar` terang yang menyatu dengan canvas (`backgroundColor: #F5F7FA`, `foregroundColor: #0F172A`, `surfaceTintColor: Colors.transparent`, `elevation: 0`). Hindari blok AppBar teal solid yang kaku.
- **Soft Bento Cards:** Gunakan sudut membulat `20px` (`BorderRadius.circular(20)`), latar putih bersih (`#FFFFFF`), dan pemisahan tonal atau bayangan sangat halus (`elevation: 0.5`). **Hindari border abu-abu tegas di kartu utama.**
- **Accent & Pastel Semantics:**
  - Aksen utama: `#0F766E` (`AppTheme.primaryColor`), dipakai selektif untuk CTA utama, state aktif, dan elemen sorotan.
  - Status & metrik memakai pastel lembut (amber `#FEF3C7`/`#B45309`, cyan `#CFFAFE`/`#0E7490`, hijau `#DCFCE7`/`#15803D`, merah `#FEE2E2`/`#B91C1C`, slate `#F1F5F9`/`#475569`).
- **Lint & API Hygiene:** Jangan gunakan `Color.withOpacity()` (deprecated); pakai warna hex eksplisit atau `.withValues(alpha: ...)`.

---

## 2. Navigation Shell & Header Rules
- **4-Tab Shell:** Gunakan `Scaffold` dengan `IndexedStack` + Material 3 `NavigationBar` (`Beranda`, daftar/riwayat utama, `Pesan` dengan `Badge.count` saat ada chat aktif, `Profil`).
- **Compact Light Beranda Header:** Hanya menampilkan sapaan kontekstual, nama pengguna, pill unit/role lembut, dan avatar inisial. **Jangan menaruh 3 kartu metrik atau blok gradasi berat di dalam header.**
- **No Refresh Button in AppBar:** Gunakan `RefreshIndicator` (*pull-to-refresh*) di setiap daftar; jangan menambah ikon refresh di AppBar atau header Beranda.
- **No Logout Button in AppBar:** Tombol keluar akun selalu ditempatkan di `ProfileTabView` dengan dialog konfirmasi.

---

## 3. Beranda Layout Rhythm
Susun halaman Beranda setiap role dengan urutan bernapas berikut:
1. **Compact Light Header** (sapaan + nama + pill unit/role + avatar inisial).
2. **Compact Hero CTA Card** (gradasi teal lembut untuk aksi utama role, dengan tombol pill putih di kanan).
3. **4-Column Quick Actions** (1 baris sejajar berisi 4 kotak ikon pastel membulat `52x52` ala Gojek/Halodoc; jangan gunakan `GridView.count` dengan `childAspectRatio` ketat agar aman dari overflow).
4. **3 Detached Soft Bento Metric Cards** (1 baris 3 kartu pastel ringkas di luar header).
5. **Pure-Flutter Distribution Chart Card** (grafik batang horizontal ringan dengan toggle segmen di dalam kartu).
6. **Top 3 Recent Active Items** + tombol **`Lihat Semua`** yang langsung memindahkan tab ke halaman daftar/riwayat lengkap.

---

## 4. List Search & Filter Simplification
- **Aturan 1 Baris Filter:** Jangan menumpuk 2 baris chip filter pada halaman daftar.
- Gunakan **kolom pencarian berbentuk kapsul** (`borderRadius: 28`), diikuti **tepat 1 baris horizontal**:
  - Tombol/chip **`Filter`** (`Icons.tune`) di paling kiri dengan badge angka jumlah filter sekunder aktif.
  - Diikuti chip filter frekuensi tinggi (misal status utama).
- **Filter Modal Bottom Sheet:** Opsi filter sekunder (seperti Kategori Layanan atau filter tambahan) diletakkan di dalam `showModalBottomSheet` Material 3:
  - `isScrollControlled: true`, `showDragHandle: true`, `shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28)))`.
  - Opsi memakai `Wrap` chips, dilengkapi footer sticky **`Reset`** dan tombol dinamis **`Tampilkan X ...`** yang menghitung jumlah hasil secara real-time sebelum diterapkan.

---

## 5. Floating Action Button (FAB) Pattern
- Untuk aksi tambah/buat data pada halaman daftar atau manajemen (misal *Riwayat* atau *CRUD Master Data*), jangan menaruh tombol `+` di AppBar.
- Gunakan **FAB kotak membulat (*squircle*) gaya WhatsApp Android**: `FloatingActionButton` (`RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))`, latar teal `#0F766E`, ikon `+` putih) di kanan bawah tab terkait, dan beri padding bawah `88px` pada `ListView`.

---

## 6. Shared Components & Verification
- **Komponen Bersama Wajib Pakai:**
  - `lib/features/profile/profile_tab_view.dart` untuk tab Profil seluruh role.
  - `lib/features/chat/request_chat_screen.dart` untuk jendela chat pesanan.
  - `lib/core/theme/status_styles.dart` (`StatusBadge`, `PriorityBadge`), `lib/core/utils/date_formatter.dart`, dan `lib/core/utils/maps_launcher.dart`.
- **Verifikasi Wajib:** Setelah setiap perubahan UI, jalankan `flutter analyze` (0 issues) dan `flutter test` (semua unit & widget test lulus).
