# Analisis & Rancangan Awal Sistem Monitoring Pengoperasian Ambulans RSUD

Dokumen ini berisi hasil review rancangan, analisis kebutuhan fungsional & non-fungsional, rancangan struktur data/Mock API, rekomendasi fitur AI pelengkap, serta diagram awal (Mermaid & PlantUML) yang bisa langsung dipakai sebagai bahan Bab 3 skripsi dan acuan pembangunan aplikasi Flutter.

---

## 1. Review Rancangan & Analisis Celah Penting

Secara umum, konsep sistemmu sudah **sangat realistis, terfokus, dan punya konteks bisnis nyata (RSUD)**. Berikut beberapa temuan penting dari hasil review yang perlu diperhatikan sebelum masuk ke kode:

1. **Relasi `Perawat` ↔ `Kamar` (Penting untuk Desain Data):**
   * Karena akun perawat mewakili entitas **Kamar / Bangsal Rawat Inap** (bukan individu pasien), sebaiknya satu akun login mewakili **Unit Kamar/Bangsal** (misal: *Bangsal Melati - Lt. 2*) atau akun `Perawat` yang memiliki relasi `ward_id` (ID Kamar/Bangsal).
   * *Keuntungan:* Saat perawat berganti shift, riwayat pesanan untuk kamar tersebut tetap terlihat rapi tanpa terpecah antar akun personal.
2. **Pemisahan Entitas `Supir` dan `Unit Ambulans`:**
   * Jangan menggabungkan data kendaraan (pelat nomor, tipe ambulans: *Transport / Jenazah / VIP-Rujukan*) langsung ke tabel `User` supir. Pisahkan entitas **`AmbulanceUnit`** dengan **`Driver`** sehingga saat satu ambulans sedang servis, supir tetap bisa ditugaskan ke unit lain oleh Admin.
3. **Jendela Chat Perawat ↔ Supir (Batasan Teknis Mock API vs Produksi):**
   * Chat per pesanan (`request_id`) sebaiknya **aktif hanya saat pesanan sudah di-assign ke supir** dan berubah menjadi **read-only (arsip)** setelah pesanan berstatus `COMPLETED` atau `CANCELLED`.
   * Untuk tahap Mock API / REST API biasa, chat bisa dibangun dengan **Repository Pattern** (saat ini *in-memory/mock* + *polling*, nanti kalau REST API RS mendukung WebSocket/Firebase tinggal ganti lapisan *DataSource* tanpa merombak UI).
4. **Privasi Data Pasien (Minimisasi Data):**
   * Sambil menunggu arahan resmi pihak RSUD, terapkan prinsip **data minimization**: hindari menyimpan NIK, diagnosa medis detail, atau berkas rekam medis di aplikasi ambulans. Cukup simpan:
     * **Kode / No. RM (atau inisial pasien)**,
     * **Kamar / Bangsal asal**,
     * **Kategori layanan** (*Pemulangan Rawat Inap*, *Pemulangan Jenazah*, *Rujukan RS Pusat / VIP*, *Kondisi Khusus*),
     * **Alamat tujuan + koordinat / tautan peta** untuk *refer link* navigasi.
   * Kebijakan ini sekaligus jadi poin plus saat sidang skripsi (aspek keamanan & etika data kesehatan).
5. **Kesiapan Ekstensi Masa Depan (Kredit/Insentif Supir):**
   * Walau fitur insentif belum diimplementasikan sekarang, cukup catat timestamp lengkap di setiap pesanan (`assigned_at`, `picked_up_at`, `completed_at`) serta `driver_id`. Data historis ini otomatis siap dipakai bila RSUD ingin menambahkan fitur kredit kinerja di masa depan.

---

## 2. Analisis Kebutuhan Sistem

### A. Kebutuhan Fungsional per Role (RBAC)

> [!NOTE]
> Tidak ada fitur registrasi mandiri (*self-registration*). Seluruh akun dibuat dan dikelola oleh **Admin / Organisasi RSUD**, sehingga aplikasi langsung masuk ke halaman **Login** dan otomatis mengarahkan pengguna ke dashboard sesuai rolenya.

| Role | Fitur Utama (Wajib / MVP) | Fitur Pendukung (Disarankan) |
| :--- | :--- | :--- |
| **Semua Role** | Login autentikasi (username/NIP + password), Logout, Auto-routing sesuai role. | Profil singkat (info role & kamar/unit), Ubah password, Notifikasi status pesanan. |
| **Perawat (Perwakilan Kamar)** | Membuat request ambulans (pilih kategori layanan, isi info dasar pasien/kamar, alamat tujuan/link lokasi, catatan khusus); Melihat status pesanan aktif secara berkala; Chat dengan supir yang ditugaskan. | Membatalkan request (selama masih `PENDING`), Melihat riwayat pesanan kamar, Filter status pesanan. |
| **Admin (Dispatcher RSUD)** | Melihat daftar request masuk (`PENDING`); Menyetujui & menugaskan Supir + Unit Ambulans (`ASSIGNED`) atau menolak request dengan alasan; Monitoring seluruh operasi aktif & riwayat; CRUD data Master (**Kamar/Bangsal**, **Akun User**, **Unit Ambulans**). | Dashboard ringkasan statistik harian (total aktif, selesai, unit tersedia), Filter & pencarian pesanan, Bantuan **AI Rekomendasi Prioritas/Penugasan** (lihat Bagian 3). |
| **Supir Ambulans** | Melihat daftar tugas yang ditugaskan kepadanya; Menerima/memulai penugasan & memperbarui tahapan status (`Menuju Kamar/RS` → `Dalam Perjalanan` → `Selesai`); Membuka **Refer Link Navigasi** (langsung ke Google Maps); Chat dengan perawat terkait pesanan; Mengisi catatan singkat penyelesaian. | Toggle status ketersediaan (*Siap / Tidak Bertugas*), Riwayat penugasan pribadi. |

### B. Siklus Status Pesanan (State Machine)

```mermaid
stateDiagram-v2
    [*] --> PENDING: Perawat buat request
    PENDING --> CANCELLED: Perawat membatalkan
    PENDING --> REJECTED: Admin menolak (dengan alasan)
    PENDING --> ASSIGNED: Admin setujui & tugaskan Supir + Unit
    ASSIGNED --> ON_PICKUP: Supir menuju lokasi penjemputan
    ON_PICKUP --> IN_TRANSIT: Pasien dijemput, menuju tujuan
    IN_TRANSIT --> COMPLETED: Tugas selesai & catatan disimpan
    COMPLETED --> [*]
    REJECTED --> [*]
    CANCELLED --> [*]
```

### C. Kebutuhan Non-Fungsional
* **Platform:** Android (Flutter / Dart, target minimal Android 7.0 / API 24 ke atas).
* **Arsitektur Siap Migrasi API:** Menggunakan pemisahan layer (**Presentation → Domain/State → Repository → DataSource**) sehingga mengganti **Mock DataSource** ke **REST API RSUD** nantinya cukup dilakukan di layer DataSource tanpa mengubah tampilan/logika bisnis.
* **Navigasi Eksternal:** Membuka koordinat atau alamat tujuan lewat *deep link / refer link* (`url_launcher`) ke Google Maps / aplikasi peta bawaan perangkat.
* **Keamanan Dasar:** Penyimpanan token sesi di *secure storage* (`flutter_secure_storage`), pembatasan menu berbasis role (RBAC), dan minimisasi data sensitif pasien.

---

## 3. Rekomendasi Celah Fitur AI Pelengkap (Syarat Dosen)

Karena fitur AI bersifat pelengkap dari dosen namun tetap harus masuk akal dan bisa diuji/dipertanggungjawabkan di sidang, berikut **3 opsi terbaik** yang cocok dengan alur RSUD:

| Opsi Fitur AI | Cara Kerja di Aplikasi | Kelebihan untuk Skripsi | Tantangan / Catatan |
| :--- | :--- | :--- | :--- |
| **1. AI Smart Triage & Rekomendasi Penugasan (Untuk Admin)** *(Paling Disarankan)* | Saat perawat mengirim request + catatan kondisi, AI otomatis memberi label **Prioritas** (*Darurat / Prioritas / Reguler*), **rekomendasi tipe ambulans** (*Transport / Jenazah / VIP-Rujukan*), dan **rekomendasi supir** (yang paling siap & beban trip harian paling rendah). Admin tetap mengambil keputusan akhir (*human-in-the-loop*). | Sangat relevan dengan judul monitoring operasional; mudah dievaluasi akurasi klasifikasinya dengan *dataset* skenario simulasi untuk Bab 4; bisa pakai **Gemini API (Structured Output)** atau **model ML ringan** (misal *Naive Bayes / Decision Tree*). | Jika pakai LLM API butuh koneksi internet & API key; jika pakai ML sederhana lokal tidak perlu biaya API. |
| **2. AI Ringkasan Laporan Operasional (Untuk Admin & Supir)** | Satu tombol *"Buat Ringkasan Tugas"* yang mengolah detail pesanan + riwayat chat Perawat–Supir menjadi ringkasan laporan operasional terstruktur (waktu, kendala lapangan, status akhir) untuk arsip RS. | Implementasi cepat via Gemini API; langsung memanfaatkan fitur chat yang sudah ada di rancanganmu. | Evaluasi akademis di Bab 4 cenderung kualitatif (uji *usability* / kualitas ringkasan), bukan akurasi numerik. |
| **3. OCR Odometer / Nomor Surat On-Device (Google ML Kit)** | Supir memfoto odometer ambulans saat mulai & selesai tugas (atau nomor surat pengantar) → AI *Text Recognition* otomatis mengekstrak angkanya ke form. | Berjalan **100% offline di Android** (gratis tanpa biaya API), mudah didemokan langsung di depan penguji, sangat jelas metrik ujinya (akurasi pembacaan karakter). | Butuh pengujian pencahayaan kamera; sedikit kurang terasa "cerdas" jika dosen mengharapkan AI berbasis pengambilan keputusan/NLP. |

> [!TIP]
> **Rekomendasi Utama:** **Opsi 1 (AI Prioritas & Rekomendasi Penugasan untuk Admin)** adalah titik tengah terbaik—langsung menempel pada alur utama tanpa menambah halaman rumit, tetap menjaga Admin sebagai pengambil keputusan, dan sangat kuat untuk dibahas di Bab 3 & Bab 4.

---

## 4. Rancangan Struktur Data & Mock REST API

### A. Diagram Entitas Data (ERD)

```mermaid
erDiagram
    WARD ||--o{ USER : "memiliki (perawat)"
    WARD ||--o{ AMBULANCE_REQUEST : "mengajukan"
    USER ||--o{ AMBULANCE_REQUEST : "membuat / menangani"
    AMBULANCE_UNIT ||--o{ AMBULANCE_REQUEST : "digunakan pada"
    AMBULANCE_REQUEST ||--o{ CHAT_MESSAGE : "memiliki"
    USER ||--o{ CHAT_MESSAGE : "mengirim"

    WARD {
        string id PK
        string name
        string floor
        string building
    }

    USER {
        string id PK
        string username
        string full_name
        string role "NURSE | ADMIN | DRIVER"
        string ward_id FK "nullable"
        boolean is_available "untuk driver"
        boolean is_active
    }

    AMBULANCE_UNIT {
        string id PK
        string plate_number
        string vehicle_type "TRANSPORT | HEARSE | VIP_REFERRAL"
        string status "AVAILABLE | IN_USE | MAINTENANCE"
    }

    AMBULANCE_REQUEST {
        string id PK
        string request_code
        string ward_id FK
        string nurse_id FK
        string admin_id FK "nullable"
        string driver_id FK "nullable"
        string unit_id FK "nullable"
        string service_category "DISCHARGE | DECEASED | VIP_REFERRAL | SPECIAL"
        string patient_ref_code
        string destination_address
        string maps_refer_url
        string notes
        string ai_priority_label "HIGH | MEDIUM | NORMAL"
        string ai_recommendation_reason
        string status
        string rejection_reason "nullable"
        string completion_notes "nullable"
        datetime created_at
        datetime assigned_at
        datetime completed_at
    }

    CHAT_MESSAGE {
        string id PK
        string request_id FK
        string sender_id FK
        string message_text
        datetime sent_at
    }
```

### B. Kontrak Endpoint Mock REST API

Seluruh endpoint berikut akan kita simulasikan terlebih dahulu lewat *Mock Repository* lokal di Flutter (dengan struktur JSON identik REST API agar nanti mudah disambungkan ke backend RSUD):

* **Autentikasi**
  * `POST /api/v1/auth/login` → Mengembalikan `access_token` dan objek `user` (beserta `role` & `ward_id`).
  * `GET /api/v1/auth/me` → Profil user aktif.
  * `POST /api/v1/auth/logout` → Menghapus sesi.
* **Manajemen Pesanan Ambulans**
  * `GET /api/v1/requests?status=&ward_id=&driver_id=` → Daftar pesanan (otomatis terfilter sesuai role).
  * `GET /api/v1/requests/{id}` → Detail pesanan lengkap (termasuk info unit, supir, dan *refer link* peta).
  * `POST /api/v1/requests` *(Perawat)* → Membuat request baru (+ memicu analisis AI prioritas/rekomendasi).
  * `PATCH /api/v1/requests/{id}/assign` *(Admin)* → Menyetujui request & menetapkan `driver_id` + `unit_id`.
  * `PATCH /api/v1/requests/{id}/reject` *(Admin)* → Menolak request dengan `rejection_reason`.
  * `PATCH /api/v1/requests/{id}/status` *(Supir / Perawat)* → Memperbarui status operasional (`ON_PICKUP`, `IN_TRANSIT`, `COMPLETED`, atau `CANCELLED`).
* **Chat per Pesanan (Perawat ↔ Supir)**
  * `GET /api/v1/requests/{id}/messages` → Mengambil riwayat pesan pada pesanan tersebut.
  * `POST /api/v1/requests/{id}/messages` → Mengirim pesan baru.
* **Master Data (CRUD Admin)**
  * `GET / POST / PUT / DELETE /api/v1/admin/users`
  * `GET / POST / PUT / DELETE /api/v1/admin/wards`
  * `GET / POST / PUT / DELETE /api/v1/admin/ambulances`
* **Layanan AI (Opsional Endpoint / Client-side Service)**
  * `POST /api/v1/ai/recommend-dispatch` → Menerima detail request + daftar supir/unit tersedia, mengembalikan rekomendasi prioritas, tipe unit, dan supir.

---

## 5. Kode PlantUML Siap Pakai (Untuk Laporan Skripsi)

Kamu bisa menyalin kode berikut langsung ke editor PlantUML (seperti `plantuml.com` atau ekstensi PlantUML di IDE) untuk menghasilkan gambar diagram Bab 3.

### A. Use Case Diagram

```plantuml
@startuml
left to right direction
skinparam packageStyle rectangle

actor "Perawat\n(Perwakilan Kamar)" as Nurse
actor "Admin\n(Dispatcher RSUD)" as Admin
actor "Supir Ambulans" as Driver
actor "Aplikasi Peta Eksternal\n(Google Maps)" as Maps

rectangle "Sistem Monitoring Pengoperasian Ambulans RSUD" {
  usecase "Login & Autentikasi" as UC_Login
  usecase "Buat Request Ambulans" as UC_CreateReq
  usecase "Pantau Status & Riwayat Pesanan" as UC_TrackReq
  usecase "Batalkan Request (Pending)" as UC_CancelReq
  usecase "Verifikasi & Tugaskan Supir/Unit" as UC_Assign
  usecase "Lihat Rekomendasi AI\n(Prioritas & Penugasan)" as UC_AI
  usecase "Kelola Master Data\n(User, Kamar, Unit Ambulans)" as UC_CRUD
  usecase "Monitoring Seluruh Operasional" as UC_Monitor
  usecase "Terima & Update Status Tugas" as UC_UpdateStatus
  usecase "Buka Refer Link Navigasi" as UC_Nav
  usecase "Chat Terkait Pesanan" as UC_Chat
}

Nurse --> UC_Login
Admin --> UC_Login
Driver --> UC_Login

Nurse --> UC_CreateReq
Nurse --> UC_TrackReq
Nurse --> UC_CancelReq
Nurse --> UC_Chat

Admin --> UC_Assign
Admin --> UC_CRUD
Admin --> UC_Monitor
UC_Assign ..> UC_AI : <<include>>

Driver --> UC_UpdateStatus
Driver --> UC_Nav
Driver --> UC_Chat
UC_Nav --> Maps
@enduml
```

### B. Sequence Diagram (Alur Pemesanan Hingga Tugas Selesai)

```plantuml
@startuml
actor Perawat
actor Admin
actor Supir
participant "Aplikasi Flutter\n(RSUD Ambulans)" as App
participant "AI Dispatch Service" as AI
participant "REST API / Mock API" as API
participant "Google Maps\n(Refer Link)" as Maps

Perawat -> App : Buat Request Ambulans (Kamar, Kategori, Tujuan)
App -> API : POST /requests
API -> AI : Analisis Prioritas & Rekomendasi Unit/Supir
AI --> API : Label Prioritas + Rekomendasi
API --> App : Request tersimpan (status: PENDING)

Admin -> App : Buka daftar request masuk & rekomendasi AI
Admin -> App : Pilih Supir + Unit Ambulans & Setujui
App -> API : PATCH /requests/{id}/assign
API --> App : Status -> ASSIGNED

Supir -> App : Lihat detail tugas masuk
Supir -> App : Kirim pesan konfirmasi ke Perawat
App -> API : POST /requests/{id}/messages
Perawat -> App : Balas chat lokasi jemput / detail kamar

Supir -> App : Update status -> ON_PICKUP / IN_TRANSIT
App -> API : PATCH /requests/{id}/status
Supir -> App : Klik Refer Link Tujuan
App -> Maps : Buka tautan navigasi eksternal

Supir -> App : Selesaikan tugas + isi catatan selesai
App -> API : PATCH /requests/{id}/status (COMPLETED)
API --> App : Pesanan selesai & chat menjadi arsip
@enduml
```

---

## 6. Struktur Proyek Flutter yang Direncanakan

Saat kita masuk ke tahap setup proyek, struktur *feature-first* berikut sangat bersih, mudah dikembangkan bertahap, dan enak dijelaskan di skripsi:

```text
lib/
├── core/
│   ├── constants/        # Role, enum status, kategori layanan
│   ├── theme/            # Warna & tema aplikasi RSUD
│   ├── network/          # HTTP client / mock toggle
│   └── utils/            # Helper url_launcher (refer link Maps), formatter
├── data/
│   ├── models/           # User, Ward, AmbulanceUnit, AmbulanceRequest, ChatMessage
│   ├── datasources/      # mock_data_source.dart (nanti tinggal tambah remote_data_source.dart)
│   └── repositories/     # Implementasi repository (auth, request, chat, admin, ai)
├── features/
│   ├── auth/             # Login & session guard
│   ├── nurse/            # Dashboard kamar, form buat request, detail status
│   ├── admin/            # Monitoring, approval + rekomendasi AI, CRUD master data
│   ├── driver/           # Daftar tugas, update status step-by-step, tombol navigasi
│   └── chat/             # Jendela chat per pesanan (dipakai bersama Perawat & Supir)
└── main.dart
```
