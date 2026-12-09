# Kontrak REST API RSUD (`v1`)

Dokumen ini merinci spesifikasi kontrak REST API untuk aplikasi **RSUD Ambulance Monitoring System**. Saat ini seluruh endpoint disimulasikan oleh `MockDataSource` dan repository `Mock*` di `lib/data/repositories/`. Ketika backend RSUD siap, implementasi `RemoteDataSource` / `Remote*Repository` cukup mengikuti kontrak di bawah ini tanpa mengubah lapisan UI maupun `ChangeNotifier` provider.

---

## 1. Konvensi Umum

- **Base URL:** `https://<host-rsud>/api/v1` *(disimpan di `.env`, tidak di-commit ke Git)*
- **Autentikasi:** `Authorization: Bearer <access_token>` pada seluruh endpoint selain `POST /auth/login`.
- **Format Body & Respons:** `application/json; charset=utf-8`
- **Format Timestamp:** ISO-8601 UTC (`2026-12-09T11:30:00Z`).
- **Struktur Envelope Respons:**

```json
{
  "success": true,
  "message": "OK",
  "data": {}
}
```

### Kode Status HTTP Standar

| Kode | Arti | Contoh Kondisi |
| :--- | :--- | :--- |
| `200` / `201` | Berhasil | Data ditemukan / sumber daya berhasil dibuat |
| `400` | Bad Request | Format payload tidak valid |
| `401` | Unauthorized | Token tidak ada, kedaluwarsa, atau kredensial salah |
| `403` | Forbidden | Role tidak berhak mengakses endpoint (RBAC) |
| `404` | Not Found | `request_id`, `user_id`, `ward_id`, atau `unit_id` tidak ditemukan |
| `409` | Conflict | Username / pelat nomor duplikat, atau entitas masih terikat operasi aktif |
| `422` | Unprocessable Entity | Validasi bisnis gagal (mis. membatalkan request yang sudah `ASSIGNED`, atau chat saat status terminal) |
| `500` | Internal Server Error | Kesalahan server RSUD |

---

## 2. Pemetaan Nilai Enum (REST String ↔ Dart Enum)

Mengacu pada `lib/core/constants/app_enums.dart`:

| Kategori | Nilai JSON REST API | Nilai Dart Enum |
| :--- | :--- | :--- |
| **UserRole** | `NURSE`, `ADMIN`, `DRIVER` | `UserRole.nurse`, `UserRole.admin`, `UserRole.driver` |
| **ServiceCategory** | `DISCHARGE`, `DECEASED`, `VIP_REFERRAL`, `SPECIAL` | `ServiceCategory.discharge`, `ServiceCategory.deceased`, `ServiceCategory.vipReferral`, `ServiceCategory.special` |
| **AmbulanceVehicleType** | `TRANSPORT`, `HEARSE`, `VIP_REFERRAL` | `AmbulanceVehicleType.transport`, `AmbulanceVehicleType.hearse`, `AmbulanceVehicleType.vipReferral` |
| **AmbulanceUnitStatus** | `AVAILABLE`, `IN_USE`, `MAINTENANCE` | `AmbulanceUnitStatus.available`, `AmbulanceUnitStatus.inUse`, `AmbulanceUnitStatus.maintenance` |
| **RequestStatus** | `PENDING`, `ASSIGNED`, `ON_PICKUP`, `IN_TRANSIT`, `COMPLETED`, `REJECTED`, `CANCELLED` | `RequestStatus.pending`, `RequestStatus.assigned`, `RequestStatus.onPickup`, `RequestStatus.inTransit`, `RequestStatus.completed`, `RequestStatus.rejected`, `RequestStatus.cancelled` |
| **AiPriorityLevel** | `HIGH`, `MEDIUM`, `NORMAL` | `AiPriorityLevel.high`, `AiPriorityLevel.medium`, `AiPriorityLevel.normal` |

---

## 3. Endpoint Autentikasi

### `POST /auth/login`
Mengautentikasi pengguna (tidak ada registrasi mandiri).

**Request:**
```json
{
  "username": "perawat_melati",
  "password": "******"
}
```

**Response `200`:**
```json
{
  "success": true,
  "data": {
    "access_token": "eyJhbGciOi...",
    "user": {
      "id": "user-nurse-1",
      "username": "perawat_melati",
      "full_name": "Ns. Siti Rahmawati (Bangsal Melati)",
      "role": "NURSE",
      "ward_id": "ward-1",
      "is_available": true,
      "is_active": true,
      "today_trip_count": 0
    }
  }
}
```

### `GET /auth/me`
Mengambil profil pengguna aktif berdasarkan Bearer token.

### `PATCH /auth/password`
Mengubah kata sandi pengguna aktif (`current_password`, `new_password` minimal 6 karakter).

### `POST /auth/logout`
Menginvalidasi token sesi aktif.

---

## 4. Endpoint Manajemen Pesanan Ambulans

Mengacu pada kontrak `RequestRepository` (`lib/data/repositories/request_repository.dart`) dan model `AmbulanceRequest` (`lib/data/models/ambulance_request.dart`).

### `GET /requests`
Mengambil daftar pesanan dengan filter opsional query string:
- `status` (`PENDING` | `ASSIGNED` | `ON_PICKUP` | `IN_TRANSIT` | `COMPLETED` | `REJECTED` | `CANCELLED`)
- `ward_id` (filter untuk Perawat/Bangsal)
- `driver_id` (filter untuk Supir)

**Catatan RBAC:** Backend membatasi cakupan data sesuai token (`NURSE` hanya melihat pesanan bangsalnya; `DRIVER` hanya melihat tugas yang ditugaskan kepadanya; `ADMIN` melihat seluruh data).

### `GET /requests/{id}`
Mengambil detail satu pesanan beserta informasi `ai_recommendation`, relasi `ward`, `driver`, `unit`, dan `maps_refer_url`.

### `POST /requests` *(Role: `NURSE`)*
Membuat pesanan baru dan memicu analisis awal `AiDispatchService`.

**Request:**
```json
{
  "ward_id": "ward-1",
  "service_category": "VIP_REFERRAL",
  "patient_ref_code": "RM-2026-0888",
  "destination_address": "RSUPN Dr. Cipto Mangunkusumo, Jakarta Pusat",
  "maps_refer_url": "https://maps.google.com/?q=RSUPN+Dr.+Cipto+Mangunkusumo",
  "notes": "Pasien cito butuh oksigen portabel."
}
```

**Response `201`:**
```json
{
  "success": true,
  "data": {
    "id": "req-5",
    "request_code": "AMB-2026-005",
    "ward_id": "ward-1",
    "nurse_id": "user-nurse-1",
    "admin_id": null,
    "driver_id": null,
    "unit_id": null,
    "service_category": "VIP_REFERRAL",
    "patient_ref_code": "RM-2026-0888",
    "destination_address": "RSUPN Dr. Cipto Mangunkusumo, Jakarta Pusat",
    "maps_refer_url": "https://maps.google.com/?q=RSUPN+Dr.+Cipto+Mangunkusumo",
    "notes": "Pasien cito butuh oksigen portabel.",
    "ai_recommendation": {
      "priority_level": "HIGH",
      "recommended_vehicle_type": "VIP_REFERRAL",
      "recommended_driver_id": "user-driver-1",
      "recommended_unit_id": "unit-3",
      "reason": "Kategori \"Rujukan RS Pusat / VIP\" dipetakan ke Prioritas Tinggi..."
    },
    "status": "PENDING",
    "rejection_reason": null,
    "completion_notes": null,
    "created_at": "2026-12-09T11:30:00Z",
    "assigned_at": null,
    "completed_at": null
  }
}
```

### `PATCH /requests/{id}/assign` *(Role: `ADMIN`)*
Menyetujui pesanan berstatus `PENDING` dan menugaskan supir + unit ambulans.
- **Aturan Bisnis:** Hanya valid jika pesanan berstatus `PENDING`, supir berstatus `is_active && is_available`, dan unit berstatus `AVAILABLE`. Saat berhasil, status unit berubah menjadi `IN_USE` dan `today_trip_count` supir bertambah 1.

**Request:**
```json
{
  "driver_id": "user-driver-1",
  "unit_id": "unit-1"
}
```

### `PATCH /requests/{id}/reject` *(Role: `ADMIN`)*
Menolak pesanan berstatus `PENDING` (`rejection_reason` wajib tidak kosong).

**Request:**
```json
{
  "rejection_reason": "Seluruh unit ambulans sedang bertugas."
}
```

### `PATCH /requests/{id}/status` *(Role: `NURSE` / `DRIVER`)*
Memperbarui siklus status pesanan:
- `NURSE`: `PENDING` → `CANCELLED`
- `DRIVER`: `ASSIGNED` → `ON_PICKUP` → `IN_TRANSIT` → `COMPLETED`

**Request (contoh penyelesaian oleh Supir):**
```json
{
  "status": "COMPLETED",
  "completion_notes": "Pasien telah tiba di IGD RS rujukan dengan aman."
}
```

### `POST /requests/{id}/ai-refresh` *(Role: `ADMIN`)*
Meminta ulang rekomendasi AI untuk pesanan berstatus `PENDING` agar mempertimbangkan kondisi terbaru ketersediaan supir dan unit.

---

## 5. Endpoint Chat per Pesanan (`Perawat ↔ Supir`)

Mengacu pada kontrak `ChatRepository` (`lib/data/repositories/chat_repository.dart`).

### `GET /requests/{id}/messages`
Mengambil daftar `ChatMessage` urut waktu terlama ke terbaru (`sent_at` ascending).

### `POST /requests/{id}/messages`
Mengirim pesan baru pada `request_id` terkait.
- **Aturan Bisnis:** Hanya diizinkan jika `status` pesanan berada pada status aktif (`ASSIGNED`, `ON_PICKUP`, atau `IN_TRANSIT`). Jika berstatus `PENDING`, `COMPLETED`, `REJECTED`, atau `CANCELLED`, server mengembalikan `422 Unprocessable Entity` (arsip *read-only*).

**Request:**
```json
{
  "message_text": "Pasien sudah siap di lobi Bangsal Melati."
}
```

---

## 6. Endpoint Master Data Admin (`Role: ADMIN`)

Mengacu pada kontrak `AdminRepository` (`lib/data/repositories/admin_repository.dart`).

### Pengguna (`/admin/users`)
- `GET /admin/users?role=` — Daftar akun (filter opsional berdasarkan role).
- `POST /admin/users` — Buat akun baru (validasi: username minimal 4 karakter tanpa spasi & unik, password minimal 6 karakter, `NURSE` wajib memiliki `ward_id` valid).
- `PUT /admin/users/{id}` — Perbarui profil/role/ketersediaan/status aktif & opsional `new_password`.
- `DELETE /admin/users/{id}` — Hapus akun (ditolak `409 Conflict` jika menghapus akun diri sendiri atau akun masih terkait pesanan aktif non-terminal).

### Kamar / Bangsal (`/admin/wards`)
- `GET /admin/wards`
- `POST /admin/wards` — Field: `name`, `floor`, `building`.
- `PUT /admin/wards/{id}`
- `DELETE /admin/wards/{id}` — Ditolak `409 Conflict` jika masih ada perawat aktif atau pesanan berjalan pada bangsal tersebut.

### Unit Ambulans (`/admin/ambulances`)
- `GET /admin/ambulances?status=`
- `POST /admin/ambulances` — Field: `plate_number` (unik, dinormalisasi uppercase), `vehicle_type`, `status`.
- `PUT /admin/ambulances/{id}`
- `DELETE /admin/ambulances/{id}` — Ditolak `409 Conflict` jika unit berstatus `IN_USE` atau terkait pesanan aktif.

---

## 7. Endpoint Layanan AI Opsional

### `POST /ai/recommend-dispatch` *(Role: `ADMIN` / Internal Service)*
Digunakan apabila mesin inferensi AI dijalankan di sisi server (misal integrasi LLM / Gemini API di backend). Mengirim detail `service_category`, `notes`, `destination_address`, serta ringkasan supir & unit tersedia; mengembalikan objek `AiDispatchRecommendation`.

---

## 8. Catatan Migrasi `MockDataSource` → `RemoteDataSource`

1. Pertahankan seluruh interface `RequestRepository`, `ChatRepository`, `AdminRepository`, dan `AiDispatchService`.
2. Buat `RemoteDataSource` (mis. dengan package `http` atau `dio`) yang membaca `BASE_URL` dari konfigurasi `.env` dan menyimpan token sesi secara aman.
3. Buat implementasi `RemoteRequestRepository`, `RemoteChatRepository`, dan `RemoteAdminRepository`, lalu injeksikan di `main.dart` berdasarkan flag konfigurasi (mock vs remote) tanpa mengubah provider maupun layer UI.
