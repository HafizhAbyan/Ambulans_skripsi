# Evaluasi AI Dispatch Service (Bahan Bab 4 Skripsi)

Dokumen ini mendokumentasikan spesifikasi aturan, metrik pengujian, dan tabel skenario uji untuk modul **`AiDispatchService`** (`lib/data/services/ai_dispatch_service.dart`) sebagai fitur AI pelengkap pada sistem monitoring ambulans RSUD.

---

## 1. Gambaran Umum & Prinsip *Human-in-the-Loop*

`AiDispatchService` membantu Admin Dispatcher RSUD mempercepat verifikasi permintaan ambulans yang masuk dengan menghasilkan rekomendasi terstruktur (`AiDispatchRecommendation`):
- **Label Prioritas (`AiPriorityLevel`):** `HIGH` (*Prioritas Tinggi*), `MEDIUM` (*Prioritas Sedang*), atau `NORMAL` (*Reguler*).
- **Rekomendasi Tipe Kendaraan (`AmbulanceVehicleType`):** `TRANSPORT`, `HEARSE`, atau `VIP_REFERRAL`.
- **Rekomendasi Supir (`recommendedDriverId`)** dan **Rekomendasi Unit (`recommendedUnitId`)**.
- **Alasan Singkat (`reason`):** Penjelasan transparan yang ditampilkan di kartu detail Admin.

Sesuai prinsip **Human-in-the-loop**, hasil AI bersifat **rekomendasi awal**, bukan keputusan otomatis. Admin tetap memverifikasi dan dapat mengganti supir maupun unit sebelum menekan tombol penugasan.

---

## 2. Spesifikasi Aturan `RuleBasedAiDispatchService`

Implementasi baseline saat ini (`RuleBasedAiDispatchService`) bekerja secara deterministik berdasarkan kategori layanan, ekstraksi kata kunci teks (`notes` + `destinationAddress` *lowercase*), serta kondisi armada/supir:

1. **Klasifikasi Prioritas (`_determinePriority`):**
   - **Prioritas Tinggi (`HIGH`):** Jika `serviceCategory == ServiceCategory.vipReferral` **ATAU** teks mengandung salah satu kata kunci urgensi tinggi:
     `darurat`, `kritis`, `segera`, `icu`, `oksigen`, `cito`, `rujukan cepat`, `pejabat`, `vip`.
   - **Prioritas Sedang (`MEDIUM`):** Jika bukan `HIGH`, dan `serviceCategory == ServiceCategory.deceased` **ATAU** `serviceCategory == ServiceCategory.special` **ATAU** teks mengandung salah satu kata kunci menengah:
     `jenazah`, `meninggal`, `rujukan`, `kursi roda`, `brankar`, `prioritas`.
   - **Reguler (`NORMAL`):** Selain kondisi di atas (umumnya `ServiceCategory.discharge` tanpa kata kunci urgensi).

2. **Pemetaan Tipe Unit Ambulans (`_determineVehicleType`):**
   - `ServiceCategory.deceased` → `AmbulanceVehicleType.hearse` (*Ambulans Jenazah*)
   - `ServiceCategory.vipReferral` → `AmbulanceVehicleType.vipReferral` (*Ambulans Rujukan / VIP*)
   - `ServiceCategory.discharge` / `ServiceCategory.special` → `AmbulanceVehicleType.transport` (*Ambulans Transport*)
   - *Fallback:* Jika tidak ada unit bertipe cocok yang berstatus `available`, sistem memilih unit `available` lain yang tersedia.

3. **Pemilihan Supir (`eligibleDrivers`):**
   - Filter supir dengan syarat `role == UserRole.driver && isActive && isAvailable`.
   - Urutkan berdasarkan `todayTripCount` terkecil (*workload balancing*) dan pilih urutan pertama.

---

## 3. Metrik Evaluasi untuk Bab 4

Untuk keperluan analisis dan pembahasan Bab 4 skripsi, pengujian dilakukan dengan metrik berikut:

| Metrik | Rumus / Definisi | Target Evaluasi |
| :--- | :--- | :--- |
| **Akurasi Klasifikasi Prioritas** | $\frac{\text{Jumlah prediksi prioritas tepat}}{\text{Total skenario uji}} \times 100\%$ | Mengukur ketepatan label `HIGH`, `MEDIUM`, `NORMAL` terhadap *ground truth* pakar/dispatcher |
| **Confusion Matrix (3 Kelas)** | Matriks aktual vs prediksi untuk `HIGH`, `MEDIUM`, `NORMAL` | Mengidentifikasi kesalahan klasifikasi (mis. kasus darurat yang terbaca `NORMAL`) |
| **Precision, Recall, F1-Score** | Dihitung per kelas prioritas (`HIGH`, `MEDIUM`, `NORMAL`) | Memastikan kelas `HIGH` memiliki *Recall* tinggi agar kasus darurat tidak terlewat |
| **Vehicle Match Rate** | Persentase ketepatan rekomendasi tipe unit terhadap kategori layanan & ketersediaan | Mengukur konsistensi pemetaan tipe unit serta mekanisme *fallback* |
| **Workload Balance Check** | Persentase pemilihan supir dengan `todayTripCount` terendah di antara supir `isAvailable` | Memverifikasi keadilan distribusi beban tugas supir |
| **Waktu Inferensi (Latency)** | Durasi eksekusi `analyzeAndRecommend()` (milidetik) | Pembanding efisiensi rule-based lokal vs LLM API (jika dibandingkan) |

---

## 4. Tabel Skenario Uji (Siap Diisi Saat Pengambilan Data Bab 4)

Gunakan skenario simulasi berikut (dapat ditambah hingga 20–30 skenario untuk memperkaya dataset evaluasi Bab 4):

| ID | Kategori (`ServiceCategory`) | Catatan & Tujuan (*Input Teks*) | Kondisi Armada/Supir | Expected Prioritas | Expected Tipe Unit | Actual Prioritas | Actual Unit | Cocok? | Catatan |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `AI-01` | `discharge` | `"Pasien pulang ke Jl. Melati No. 10"` | Semua unit tersedia; Supir A (1 trip), Supir B (3 trip) | `NORMAL` | `TRANSPORT` | | | [ ] | |
| `AI-02` | `discharge` | `"Pemulangan pasien pasca rawat inap, butuh brankar"` | Semua unit tersedia | `MEDIUM` | `TRANSPORT` | | | [ ] | Uji eskalasi kata kunci `brankar` |
| `AI-03` | `discharge` | `"Pasien pulang mendadak butuh oksigen segera"` | Semua unit tersedia | `HIGH` | `TRANSPORT` | | | [ ] | Uji eskalasi kata kunci `oksigen` & `segera` |
| `AI-04` | `vipReferral` | `"Rujukan ke RSUPN Cipto Mangunkusumo"` | Unit VIP tersedia | `HIGH` | `VIP_REFERRAL` | | | [ ] | Kategori `vipReferral` selalu `HIGH` |
| `AI-05` | `deceased` | `"Pemulangan jenazah ke Kec. Sukamaju"` | Unit Jenazah tersedia | `MEDIUM` | `HEARSE` | | | [ ] | Pemetaan tipe kendaraan `hearse` |
| `AI-06` | `special` | `"Kontrol hemodialisa klinik harapan"` | Unit Transport tersedia | `MEDIUM` | `TRANSPORT` | | | [ ] | Kategori `special` tanpa keyword tinggi |
| `AI-07` | `special` | `"Pasien ICU cito pindah ruang tindakan"` | Unit Transport tersedia | `HIGH` | `TRANSPORT` | | | [ ] | Uji keyword `icu` dan `cito` |
| `AI-08` | `deceased` | `"Pemulangan jenazah ke daerah luar kota"` | Unit `hearse` `MAINTENANCE`, unit `transport` `AVAILABLE` | `MEDIUM` | `TRANSPORT` *(fallback)* | | | [ ] | Uji mekanisme *fallback* unit tersedia |
| `AI-09` | `discharge` | `"Antar pasien pulang"` | Supir A (4 trip, siap), Supir B (1 trip, tidak siap), Supir C (2 trip, siap) | `NORMAL` | `TRANSPORT` (Supir C) | | | [ ] | Uji filter `isAvailable` & trip terendah |
| `AI-10` | `vipReferral` | `"Rujukan pasien kritis ke RS Pusat"` | Semua unit `IN_USE`, semua supir tidak siap | `HIGH` | `null` (Supir `null`) | | | [ ] | Uji batas saat armada kosong |

---

## 5. Analisis Kesalahan (*Error Analysis*) & Rencana Perbandingan Model

*Bagian ini diisi setelah pengambilan data pengujian:*
- **Kasus Misklasifikasi (jika ada):** Catat sinonim atau frasa medis/lokal di luar daftar kata kunci statis (misalnya `"sesak napas"`, `"ambulans gawat"`, `"tidak sadarkan diri"` yang belum masuk `_highUrgencyKeywords`).
- **Perbandingan dengan Pendekatan LLM (Opsional):** Jika pada tahap lanjutan ditambahkan implementasi `GeminiAiDispatchService` di balik kontrak `AiDispatchService`, bandingkan tabel akurasi, fleksibilitas pemahaman bahasa alami, dan latensi antara `RuleBasedAiDispatchService` vs `GeminiAiDispatchService` di subbab ini.
