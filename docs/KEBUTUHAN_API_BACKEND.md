# Kebutuhan API Backend — E-Presensi Mobile

Dokumen ini untuk tim backend (Laravel). Isinya: API apa saja yang dibutuhkan aplikasi Flutter E-Presensi, data apa yang dikirim dan diterima, validasi yang perlu dilakukan, siapa yang boleh mengakses, dan fitur mana yang masih menunggu keputusan bisnis.

- **Sumber analisis:** source code Flutter di repository `e_presensimobile` (bukan tebakan dari nama halaman). Setiap kebutuhan diberi rujukan ke file Flutter yang memakainya.
- **Tanggal analisis:** 12 Desember 2026.
- **Penting:** nama field JSON di dokumen ini adalah **usulan kontrak API**, bukan nama kolom database. Tim backend bebas menyimpan data dengan struktur tabel apa pun selama response API sesuai kesepakatan.

---

## Daftar isi

1. [Ringkasan](#1-ringkasan)
2. [Kondisi integrasi saat ini](#2-kondisi-integrasi-saat-ini)
3. [Aturan umum semua API](#3-aturan-umum-semua-api)
4. [Daftar API per fitur](#4-daftar-api-per-fitur)
   - [A. Autentikasi](#a-autentikasi)
   - [B. Profil](#b-profil)
   - [C. Presensi](#c-presensi)
   - [D. Riwayat presensi](#d-riwayat-presensi)
   - [E. Dashboard](#e-dashboard)
   - [F. Pengajuan cuti dan izin](#f-pengajuan-cuti-dan-izin)
   - [G. Persetujuan oleh Manager](#g-persetujuan-oleh-manager)
   - [H. Validasi oleh Pengawas](#h-validasi-oleh-pengawas)
   - [I. Notifikasi](#i-notifikasi)
5. [Mapping halaman ke API](#5-mapping-halaman-ke-api)
6. [Pengelompokan kebutuhan](#6-pengelompokan-kebutuhan)
7. [Pertanyaan untuk tim backend](#7-pertanyaan-untuk-tim-backend)
8. [Urutan pengerjaan yang disarankan](#8-urutan-pengerjaan-yang-disarankan)

---

## 1. Ringkasan

| Status | API |
|---|---|
| **Sudah dipakai Flutter** (kontrak sudah berjalan, jangan diubah tanpa koordinasi) | `POST /login`, `GET /me`, `POST /logout` |
| **Dibutuhkan sekarang** (UI sudah jadi, menunggu API) | Presensi hari ini, absen masuk, absen pulang, riwayat presensi, ringkasan riwayat, ringkasan dashboard, kirim pengajuan cuti/izin, notifikasi |
| **Dibutuhkan nanti** (UI belum dibuat, tapi pasti diperlukan) | Daftar dan detail pengajuan saya |
| **Menunggu keputusan bisnis** | Persetujuan Manager, validasi Pengawas, pembatalan pengajuan, lembur, deteksi Fake GPS |

Tiga role yang dikenali aplikasi: `pekerja`, `manager`, `pengawas`. Role lama `karyawan` otomatis dibaca sebagai `pekerja` oleh Flutter. Role lain ditolak dengan pesan "Role akun tidak didukung" (`lib/shared/models/user_model.dart`, `lib/app/router/app_router.dart`).

---

## 2. Kondisi integrasi saat ini

- **Base URL (development):** `https://api.sinergi.ftseisiak.com/api`. Bisa diganti saat build dengan `--dart-define=API_BASE_URL=...`. Build rilis wajib HTTPS (`lib/app/router/app_router.dart`).
- **Endpoint yang sudah dipanggil Flutter:** hanya `POST /login`, `GET /me`, `POST /logout` (`lib/features/auth/data/auth_service.dart`).
- **Belum terhubung ke server:**
  - Halaman **Presensi**: GPS dan foto sudah diambil, tetapi hasilnya hanya disimpan di layar dengan pesan "Absen masuk tersimpan di perangkat. Data belum dikirim ke server." (`lib/features/attendance/views/attendance_page.dart`).
  - Halaman **Pengajuan**: form sudah divalidasi, tetapi saat dikirim muncul pesan "Pengajuan belum dapat dikirim karena layanan pengajuan belum tersedia." (`lib/features/requests/views/submission_page.dart`).
  - **Riwayat**, **Ringkasan Kehadiran**, **Aktivitas Terbaru**, **Presensi hari ini** di dashboard, dan **Notifikasi**: semuanya menampilkan keadaan kosong / "belum tersedia". Tidak ada data contoh.
- **Catatan:** saat analisis ini, `POST /login` di server development mengembalikan HTTP 500 (juga untuk body kosong). Seharusnya body kosong menghasilkan 422. Mohon dicek.

---

## 3. Aturan umum semua API

### 3.1 Header

Semua request dari Flutter mengirim:

```
Accept: application/json
```

Semua API selain `POST /login` wajib mengirim token:

```
Authorization: Bearer <token>
```

Token didapat dari `POST /login` dan disimpan di secure storage perangkat (`lib/features/auth/data/session_store.dart`).

### 3.2 Format response sukses

Flutter **sudah** membaca format berikut di `/login` dan `/me`. Supaya konsisten, mohon pakai format yang sama untuk semua endpoint baru:

```json
{
  "status": "success",
  "message": "Data berhasil diambil",
  "data": {}
}
```

| Field | Tipe | Keterangan |
|---|---|---|
| `status` | string | `"success"` jika berhasil. Flutter mengecek nilai ini di login. |
| `message` | string | Pesan singkat dalam bahasa Indonesia. Boleh ditampilkan ke pengguna. |
| `data` | object / array | Isi data. |
| `meta` | object | Opsional, hanya untuk daftar yang memakai halaman (lihat 3.5). |

> Contoh di brief awal memakai `"success": true`. Kami menyarankan tetap memakai `"status": "success"` karena Flutter sudah memakainya. Jika tim backend ingin mengganti ke `success: true`, kabari dulu karena kode login di Flutter harus diubah.

### 3.3 Format response error

Flutter mengambil pesan error dengan urutan ini (`_errorMessage` di `auth_service.dart`):

1. `message` (string) jika ada dan tidak kosong.
2. Jika tidak ada, pesan pertama dari `errors` (format validasi Laravel).

```json
{
  "status": "error",
  "message": "Tanggal selesai tidak boleh sebelum tanggal mulai.",
  "errors": {
    "end_date": ["Tanggal selesai tidak boleh sebelum tanggal mulai."]
  }
}
```

Pesan di `message` dan `errors` **akan ditampilkan langsung ke pengguna**, jadi mohon gunakan bahasa Indonesia yang jelas dan jangan sertakan detail teknis (stack trace, query SQL).

### 3.4 HTTP status code

| Kode | Kapan dipakai | Yang dilakukan Flutter |
|---|---|---|
| 200 | Berhasil mengambil / mengubah data | Tampilkan data |
| 201 | Berhasil membuat data baru (presensi, pengajuan) | Tampilkan pesan sukses |
| 401 | Token tidak ada / tidak valid / kedaluwarsa | Hapus sesi, kembali ke login (sudah berjalan di `GET /me`) |
| 403 | Token valid tapi role tidak boleh mengakses | Hapus sesi di `GET /me`; untuk API lain tampilkan pesan |
| 404 | Data tidak ditemukan | Tampilkan pesan |
| 409 | Konflik aturan, misalnya sudah absen masuk hari ini | Tampilkan `message` |
| 413 | File terlalu besar | Tampilkan pesan |
| 422 | Validasi gagal | Tampilkan `message` / `errors` |
| 429 | Terlalu banyak percobaan (misalnya login) | Tampilkan pesan |
| 500 | Error server | Tampilkan pesan umum |

Flutter memakai batas waktu 15 detik per request.

### 3.5 Daftar dengan halaman (pagination)

Untuk daftar yang bisa panjang (riwayat, pengajuan, notifikasi):

```
GET /api/...?page=1&per_page=20
```

```json
{
  "status": "success",
  "message": "Data berhasil diambil",
  "data": [ ... ],
  "meta": { "current_page": 1, "per_page": 20, "total": 57, "last_page": 3 }
}
```

### 3.6 Format tanggal dan waktu

| Jenis | Format | Contoh |
|---|---|---|
| Tanggal saja | `YYYY-MM-DD` | `2026-12-12` |
| Tanggal dan waktu | ISO 8601 **dengan zona waktu** | `2026-12-12T07:42:10+07:00` |

- Mohon selalu sertakan zona waktu (`+07:00` atau `Z`) agar jam tidak bergeser di perangkat.
- **Waktu server adalah waktu resmi presensi.** Waktu dari perangkat hanya data pendukung karena jam HP bisa diubah pengguna. (Lihat pertanyaan Q1.)

### 3.7 Upload file

Request yang membawa file (foto presensi, lampiran pengajuan) dikirim sebagai **`multipart/form-data`**, bukan JSON. Field teks dikirim sebagai form field biasa di request yang sama. Response tetap JSON.

---

## 4. Daftar API per fitur

Endpoint ditulis lengkap dengan prefix `/api`. Karena base URL Flutter sudah berakhiran `/api`, Flutter akan memanggil misalnya `{baseUrl}/attendance/today`.

### A. Autentikasi

#### A1. Login — *sudah dipakai Flutter*

- **Tujuan:** masuk dan mendapatkan token.
- **Method / endpoint:** `POST /api/login`
- **Role:** publik (belum login).
- **Content-Type:** `application/json`
- **Dipakai di:** `lib/features/auth/presentation/login_screen.dart`, `auth_service.dart` → `login()`.

**Data dari Flutter:**

| Field | Tipe | Wajib | Keterangan |
|---|---|---|---|
| `email` | string | Ya | Sudah di-trim. Flutter hanya cek format dasar (ada `@`). |
| `password` | string | Ya | |

**Validasi backend:** email dan password wajib; kredensial cocok; akun aktif; role termasuk `pekerja`/`manager`/`pengawas` (atau `karyawan`). Disarankan membatasi percobaan login (429).

**Data yang diterima Flutter (kontrak yang sudah berjalan):**

| Field | Tipe | Wajib | Keterangan |
|---|---|---|---|
| `status` | string | Ya | Harus `"success"`. Selain itu dianggap gagal. |
| `token` | string | Ya | Di **level atas**, bukan di dalam `data`. Tidak boleh kosong. |
| `data` | object | Ya | Objek user, lihat [Objek User](#objek-user). |
| `message` | string | Tidak | |

**Contoh request:**

```json
{ "email": "andi@contoh.com", "password": "rahasia123" }
```

**Contoh response 200:**

```json
{
  "status": "success",
  "message": "Login berhasil",
  "token": "1|xYz...",
  "data": {
    "id": 12,
    "name": "Andi Wijaya",
    "email": "andi@contoh.com",
    "role": "pekerja",
    "profile_photo": "https://api.contoh.com/storage/profil/12.jpg",
    "phone_number": "081234567890",
    "nopek": "345678",
    "position": "Operator Lapangan"
  }
}
```

**Contoh response 401/422:**

```json
{ "status": "error", "message": "Email atau password salah." }
```

#### Objek User

Dipakai oleh `/login` dan `/me` (`lib/shared/models/user_model.dart`).

| Field | Tipe | Wajib | Keterangan |
|---|---|---|---|
| `id` | integer (atau string berisi angka) | Ya | |
| `name` | string | Ya | Tidak boleh kosong. |
| `email` | string | Ya | Tidak boleh kosong. |
| `role` | string | Ya | `pekerja`, `manager`, `pengawas` (huruf besar/kecil bebas). |
| `profile_photo` | string atau `null` | Tidak | **URL lengkap** foto (https). `null` jika tidak ada; Flutter menampilkan inisial nama. |
| `phone_number` | string atau `null` | Tidak | Jika kosong tampil "Belum tersedia". |
| `nopek` | string atau `null` | Tidak | Kirim sebagai **string** (bukan angka) agar nol di depan tidak hilang. |
| `position` | string atau `null` | Tidak | Jabatan. |

> Perhatian: field opsional **harus string atau `null`**. Jika dikirim sebagai angka (misalnya `"nopek": 345678`), Flutter menolak data user dan login gagal.

#### A2. Data pengguna yang sedang login / validasi sesi — *sudah dipakai Flutter*

- **Tujuan:** memvalidasi token yang tersimpan saat aplikasi dibuka, dan mengambil data user terbaru.
- **Method / endpoint:** `GET /api/me`
- **Role:** semua role yang login.
- **Dipakai di:** `auth_service.dart` → `restoreSession()` (dipanggil dari splash screen).

**Data dari Flutter:** tidak ada body. Hanya header `Authorization`.

**Validasi backend:** token valid dan belum dicabut.

**Response 200:** `{ "status": "success", "data": { ...Objek User... } }`

**Response 401 / 403:** Flutter menghapus sesi dan membuka halaman login. Jika server tidak bisa dihubungi (timeout / jaringan), Flutter tetap memakai sesi lama.

#### A3. Logout — *sudah dipakai Flutter*

- **Method / endpoint:** `POST /api/logout`
- **Role:** semua role yang login.
- **Data dari Flutter:** tidak ada body.
- **Validasi backend:** cabut token yang dipakai.
- **Response 200:** `{ "status": "success", "message": "Logout berhasil" }`
- Jika logout gagal di server, Flutter tetap menghapus sesi lokal dan menampilkan pesan dari `message`.

### B. Profil

Halaman Profil (`lib/features/profile/presentation/screen/profile_page.dart`) menampilkan: foto (atau inisial), nama, role, email, nomor HP, NOPEK, jabatan, dan tombol Keluar.

- **Semua data diambil dari Objek User** (A1/A2). **Tidak perlu endpoint profil terpisah.**
- Tidak ada fitur ubah profil, ubah foto, atau ganti password di aplikasi. Jangan dibuat untuk aplikasi ini kecuali tim memutuskan menambah fiturnya.
- **Foto profil:** kirim URL https lengkap di `profile_photo` yang bisa dibuka langsung oleh aplikasi. Jika foto butuh token untuk diakses, kabari kami (lihat Q12).
- Tombol "Lupa Password?" di login saat ini hanya menampilkan "Pemulihan password belum tersedia. Hubungi administrator." Tidak ada API yang dibutuhkan.

### C. Presensi

Alur di aplikasi (`attendance_page.dart`, `attendance_capture_service.dart`):

1. Pengguna menekan **Absen Masuk** atau **Absen Pulang**.
2. Aplikasi meminta izin lokasi, mengambil koordinat GPS (akurasi tinggi, batas 20 detik).
3. Aplikasi membuka **kamera depan** untuk foto wajah (JPEG, kualitas 85%).
4. Pengguna memeriksa foto dan lokasi, lalu menekan **Konfirmasi**.
5. Saat ini data berhenti di perangkat. **Langkah 5 inilah yang butuh API.**

Kegagalan izin lokasi, GPS mati, GPS timeout, izin kamera ditolak, atau kamera tidak tersedia **sudah ditangani di aplikasi** sebelum request dikirim. Backend tidak perlu menerima laporan kegagalan tersebut.

Aturan di sisi aplikasi saat ini: absen masuk hanya jika belum absen masuk; absen pulang hanya setelah absen masuk; setelah pulang, presensi hari itu selesai. **Backend wajib menegakkan aturan yang sama**, karena aturan di aplikasi bisa dilewati (aplikasi dibuka ulang, dua perangkat, dsb.).

#### C1. Status presensi hari ini

- **Tujuan:** mengisi kartu "Presensi hari ini" di dashboard semua role dan di halaman Presensi: status, jam masuk, jam pulang; serta menentukan tombol berikutnya (Absen Masuk / Absen Pulang / selesai).
- **Method / endpoint:** `GET /api/attendance/today`
- **Role:** `pekerja`, `manager`, `pengawas` (semua role melakukan presensi pribadi).
- **Data dari Flutter:** tidak ada.

**Data yang diterima Flutter:**

| Field | Tipe | Wajib | Keterangan |
|---|---|---|---|
| `date` | string (`YYYY-MM-DD`) | Ya | Tanggal kerja menurut server. |
| `state` | string | Ya | `belum_masuk`, `sudah_masuk`, atau `sudah_pulang`. Menentukan tombol di aplikasi. |
| `check_in_at` | string (ISO 8601) atau `null` | Ya | Jam masuk. |
| `check_out_at` | string (ISO 8601) atau `null` | Ya | Jam pulang. |
| `attendance_status` | string atau `null` | Tidak | Status kehadiran, misalnya `tepat_waktu` / `terlambat`. Nilai pasti menunggu Q3. |
| `attendance_status_label` | string atau `null` | Tidak | Teks siap tampil, misalnya "Terlambat". |
| `id` | integer atau `null` | Tidak | ID presensi hari ini jika sudah ada. |

**Contoh response 200 (sudah absen masuk):**

```json
{
  "status": "success",
  "message": "Data berhasil diambil",
  "data": {
    "id": 881,
    "date": "2026-12-12",
    "state": "sudah_masuk",
    "check_in_at": "2026-12-12T07:42:10+07:00",
    "check_out_at": null,
    "attendance_status": "tepat_waktu",
    "attendance_status_label": "Tepat Waktu"
  }
}
```

**Contoh response 200 (belum absen):** sama, dengan `state: "belum_masuk"`, `id`, `check_in_at`, `check_out_at` bernilai `null`.

#### C2. Absen masuk

- **Tujuan:** mencatat presensi masuk dengan lokasi dan foto wajah.
- **Method / endpoint:** `POST /api/attendance/check-in`
- **Role:** `pekerja`, `manager`, `pengawas`.
- **Content-Type:** `multipart/form-data`

**Data dari Flutter** (semuanya sudah tersedia di aplikasi, lihat `AttendanceLocation` dan `AttendanceEvidence` di `lib/features/attendance/models/attendance_capture.dart`):

| Field | Tipe | Wajib | Keterangan |
|---|---|---|---|
| `latitude` | number (desimal) | Ya | -90 s.d. 90. |
| `longitude` | number (desimal) | Ya | -180 s.d. 180. |
| `accuracy` | number (meter) | Ya | Akurasi GPS dari perangkat. Makin kecil makin akurat. |
| `location_recorded_at` | string (ISO 8601) | Ya | Waktu perangkat saat koordinat diambil. |
| `photo` | file (JPEG) | Ya | Foto wajah dari kamera depan. |
| `photo_taken_at` | string (ISO 8601) | Ya | Waktu perangkat saat foto diambil. |

**Validasi backend:**

- Token valid, role diizinkan.
- Belum ada absen masuk untuk pengguna ini pada tanggal kerja hari ini → jika sudah ada, kembalikan **409** dengan pesan "Anda sudah absen masuk hari ini."
- `latitude`, `longitude`, `accuracy` berupa angka dalam rentang yang benar.
- `photo` wajib, berupa gambar (`image/jpeg`; disarankan juga menerima `image/png`), ukuran maksimal sesuai kesepakatan (Q5).
- Waktu presensi yang disimpan = **waktu server**, bukan `photo_taken_at`. Waktu perangkat disimpan sebagai data pendukung.
- Aturan lokasi kerja (radius kantor/area), batas akurasi, dan jam kerja **hanya jika sudah diputuskan** tim (Q2, Q3). Jangan dikarang.
- **Fake GPS:** lihat catatan di bawah tabel response.

**Data yang diterima Flutter:** objek yang sama dengan C1 (status hari ini setelah absen), supaya kartu langsung diperbarui tanpa memanggil C1 lagi.

**Contoh request (multipart):**

```
POST /api/attendance/check-in
Authorization: Bearer 1|xYz...
Accept: application/json
Content-Type: multipart/form-data; boundary=----X

latitude=1.0456123
longitude=101.4502211
accuracy=8.5
location_recorded_at=2026-12-12T07:41:55+07:00
photo_taken_at=2026-12-12T07:42:03+07:00
photo=<file: presensi.jpg, image/jpeg>
```

**Contoh response 201:**

```json
{
  "status": "success",
  "message": "Absen masuk berhasil dicatat.",
  "data": {
    "id": 881,
    "date": "2026-12-12",
    "state": "sudah_masuk",
    "check_in_at": "2026-12-12T07:42:10+07:00",
    "check_out_at": null,
    "attendance_status": "tepat_waktu",
    "attendance_status_label": "Tepat Waktu"
  }
}
```

**Contoh response 409:**

```json
{ "status": "error", "message": "Anda sudah absen masuk hari ini." }
```

> **Tentang Fake GPS.** Aplikasi saat ini **belum memiliki deteksi Fake GPS**, dan koordinat yang dikirim **tidak bisa dipakai sendirian** untuk membuktikan lokasi asli, karena aplikasi lokasi palsu dapat mengirim koordinat apa pun dengan akurasi yang terlihat wajar. Fitur anti Fake GPS direncanakan sebagai pekerjaan terpisah. Jika nanti ditambahkan, Flutter mungkin mengirim field tambahan, misalnya penanda lokasi palsu dari sistem Android, dan backend perlu menyimpannya serta memutuskan apa yang dilakukan (tolak atau tandai untuk diperiksa). Mohon siapkan tempat untuk itu dan diskusikan aturannya (Q4). Sampai saat itu, jangan menganggap presensi "terverifikasi lokasi" hanya dari koordinat.

#### C3. Absen pulang

- **Method / endpoint:** `POST /api/attendance/check-out`
- **Role:** `pekerja`, `manager`, `pengawas`.
- **Content-Type:** `multipart/form-data`
- **Data dari Flutter:** **sama persis dengan C2** (`latitude`, `longitude`, `accuracy`, `location_recorded_at`, `photo`, `photo_taken_at`).

**Validasi backend:** seperti C2, ditambah:

- Sudah ada absen masuk hari ini → jika belum, **409** "Lakukan absen masuk terlebih dahulu."
- Belum absen pulang → jika sudah, **409** "Anda sudah absen pulang hari ini."
- Aturan presensi lintas tengah malam (shift malam) perlu diputuskan (Q3).

**Response 201:** objek C1 dengan `state: "sudah_pulang"` dan `check_out_at` terisi.

### D. Riwayat presensi

Halaman Riwayat dipakai semua role (`lib/features/history/views/history_page.dart`). Ada pilihan periode **Minggu / Bulan / Tahun**. Rentang tanggal dihitung di aplikasi (`lib/features/history/models/history_period.dart`):

- **Minggu:** Senin s.d. Minggu pada minggu berjalan.
- **Bulan:** tanggal 1 s.d. akhir bulan berjalan.
- **Tahun:** 1 Januari s.d. 31 Desember tahun berjalan.

Karena rentangnya sudah dihitung di aplikasi, API cukup menerima `start_date` dan `end_date`.

#### D1. Ringkasan riwayat

- **Tujuan:** mengisi 6 kotak "Ringkasan": **Hadir, Tepat Waktu, Terlambat, Izin, Cuti, Tanpa Keterangan** (`history_summary_section.dart`).
- **Method / endpoint:** `GET /api/attendance/summary?start_date=2026-12-07&end_date=2026-12-13`
- **Role:** `pekerja`, `manager`, `pengawas` (data milik sendiri).

**Data dari Flutter (query):**

| Field | Tipe | Wajib | Keterangan |
|---|---|---|---|
| `start_date` | string (`YYYY-MM-DD`) | Ya | |
| `end_date` | string (`YYYY-MM-DD`) | Ya | Termasuk tanggal ini. |

**Validasi backend:** format tanggal benar; `end_date` ≥ `start_date`; rentang maksimal disarankan 1 tahun (366 hari).

**Data yang diterima Flutter:**

| Field | Tipe | Keterangan |
|---|---|---|
| `start_date`, `end_date` | string | Rentang yang dipakai server. |
| `present` | integer | Hadir (jumlah hari). |
| `on_time` | integer | Tepat Waktu. |
| `late` | integer | Terlambat. |
| `permit` | integer | Izin. |
| `leave` | integer | Cuti. |
| `absent` | integer | Tanpa Keterangan. |

**Contoh response 200:**

```json
{
  "status": "success",
  "message": "Data berhasil diambil",
  "data": {
    "start_date": "2026-12-07",
    "end_date": "2026-12-13",
    "present": 4,
    "on_time": 3,
    "late": 1,
    "permit": 1,
    "leave": 0,
    "absent": 0
  }
}
```

Definisi tiap angka perlu dipastikan (Q6): apakah "Hadir" = Tepat Waktu + Terlambat, apakah hari libur/akhir pekan dihitung "Tanpa Keterangan", dan apakah hari yang belum lewat ikut dihitung.

#### D2. Daftar riwayat presensi

- **Tujuan:** mengisi bagian "Daftar presensi" di Riwayat, dan "Aktivitas Terbaru" di dashboard Pekerja (lihat E2).
- **Method / endpoint:** `GET /api/attendance/history?start_date=...&end_date=...&page=1&per_page=20`
- **Role:** `pekerja`, `manager`, `pengawas` (data milik sendiri).

**Data dari Flutter (query):** `start_date` (wajib), `end_date` (wajib), `page` (opsional, default 1), `per_page` (opsional, default 20, maks 100).

**Data yang diterima Flutter (per item):**

| Field | Tipe | Keterangan |
|---|---|---|
| `id` | integer | |
| `date` | string (`YYYY-MM-DD`) | |
| `check_in_at` | string (ISO 8601) atau `null` | |
| `check_out_at` | string (ISO 8601) atau `null` | |
| `status` | string | `tepat_waktu`, `terlambat`, `izin`, `cuti`, `tanpa_keterangan` (nilai pasti menunggu Q3/Q6). |
| `status_label` | string | Teks siap tampil, misalnya "Terlambat". |

Urutkan dari tanggal terbaru. Sertakan `meta` pagination (3.5).

**Contoh response 200:**

```json
{
  "status": "success",
  "message": "Data berhasil diambil",
  "data": [
    {
      "id": 881,
      "date": "2026-12-12",
      "check_in_at": "2026-12-12T07:42:10+07:00",
      "check_out_at": "2026-12-12T16:05:31+07:00",
      "status": "tepat_waktu",
      "status_label": "Tepat Waktu"
    },
    {
      "id": null,
      "date": "2026-12-11",
      "check_in_at": null,
      "check_out_at": null,
      "status": "izin",
      "status_label": "Izin"
    }
  ],
  "meta": { "current_page": 1, "per_page": 20, "total": 2, "last_page": 1 }
}
```

> Tampilan baris riwayat di Flutter **belum dibuat** (saat ini hanya keadaan kosong, memuat, dan gagal). Field di atas adalah kebutuhan minimum. Jika backend juga menyimpan foto atau lokasi per presensi, tidak perlu dikirim di daftar; nanti bisa dibuat endpoint detail bila dibutuhkan.

### E. Dashboard

Ketiga dashboard memakai kartu **Presensi hari ini** yang sama → **C1**. Header (sapaan, nama, jabatan, NOPEK, foto) → **Objek User** dari A1/A2.

#### E1. Ringkasan kehadiran dashboard Pekerja

- **Tujuan:** mengisi 4 kotak "Ringkasan Kehadiran" di dashboard Pekerja (`lib/features/dashboard/widgets/attendance_summary.dart`):
  - **Rasio kehadiran**
  - **Sisa cuti tahunan**
  - **Lembur** — saat ini sengaja ditulis "Kosong Sementara" karena fitur lembur belum ada (Q9)
  - **Absensi terakhir**
- **Method / endpoint:** `GET /api/dashboard/summary`
- **Role:** `pekerja`. (Dashboard Manager dan Pengawas tidak menampilkan kotak ini.)

**Data yang diterima Flutter:**

| Field | Tipe | Keterangan |
|---|---|---|
| `attendance_ratio` | number atau `null` | Persentase 0–100. Periode dan rumusnya menunggu Q7. |
| `attendance_ratio_period` | string atau `null` | Teks periode, misalnya "Desember 2026". |
| `annual_leave_remaining` | integer atau `null` | Sisa hari cuti tahunan. `null` jika belum diatur. |
| `last_attendance_at` | string (ISO 8601) atau `null` | Presensi terakhir yang tercatat. |

**Contoh response 200:**

```json
{
  "status": "success",
  "message": "Data berhasil diambil",
  "data": {
    "attendance_ratio": 95.5,
    "attendance_ratio_period": "Desember 2026",
    "annual_leave_remaining": 9,
    "last_attendance_at": "2026-12-12T07:42:10+07:00"
  }
}
```

`null` berarti "belum tersedia" dan akan ditampilkan sebagai "—". Jangan isi angka nol atau angka contoh jika datanya memang belum ada.

#### E2. Aktivitas Terbaru (dashboard Pekerja)

Bagian "Aktivitas Terbaru" menampilkan riwayat presensi terakhir (teks kosongnya: "Riwayat presensi akan muncul di sini"). **Tidak perlu endpoint baru:** Flutter akan memakai **D2** dengan `per_page=5` untuk 30 hari terakhir. Jika tim ingin aktivitas juga memuat pengajuan, kabari kami.

#### E3. Dashboard Manager

Isi saat ini: header, Presensi hari ini (**C1**), kotak informasi "Persetujuan tim", dan Akses Cepat (Absensi, Cuti, Izin, Riwayat).

- Kotak "Persetujuan tim" sengaja **tidak menampilkan angka** sampai alur persetujuan ditetapkan. Jika nanti dibutuhkan jumlah pengajuan menunggu, cukup pakai `meta.total` dari **G1** dengan filter status menunggu. Tidak perlu endpoint khusus.
- Ringkasan tim (jumlah hadir/terlambat anggota tim) **tidak ada di UI** dan tidak perlu dibuat sekarang.

#### E4. Dashboard Pengawas

Isi saat ini: header, Presensi hari ini (**C1**), kotak informasi "Validasi tim belum tersedia", dan Akses Cepat (Absensi, Riwayat). Selain C1 dan Objek User, **tidak ada API yang dibutuhkan sekarang**. Lihat bagian H.

### F. Pengajuan cuti dan izin

Halaman Pengajuan ada di tab **Pengajuan** milik **Pekerja dan Manager**. **Pengawas tidak memiliki tab ini.** (`lib/features/dashboard/widgets/dashboard_navigation_bar.dart`)

Form saat ini (`lib/features/requests/views/submission_page.dart`):

| Isian | Aturan di aplikasi |
|---|---|
| Jenis pengajuan | Wajib. Pilihan: **Cuti** atau **Izin**. |
| Tanggal mulai | Wajib. Tidak bisa memilih tanggal sebelum hari ini. |
| Tanggal selesai | Wajib. Tidak boleh sebelum tanggal mulai. Durasi (hari, termasuk tanggal mulai dan selesai) ditampilkan di aplikasi. |
| Alasan | Wajib. Maksimal **250 karakter**. |
| Lampiran | **Opsional**. Satu file **PDF, JPG, JPEG, atau PNG**, maksimal **5 MB**. |

Tidak ada pilihan jenis cuti (tahunan, sakit, dll.) dan tidak ada pilihan atasan. Jika aturan bisnis membutuhkannya, kabari kami (Q8).

#### F1. Kirim pengajuan

- **Method / endpoint:** `POST /api/leave-requests`
- **Role:** `pekerja`, `manager`. (`pengawas` ditolak dengan 403 sampai kewenangannya ditetapkan.)
- **Content-Type:** `multipart/form-data` (karena bisa membawa lampiran; tetap multipart walaupun tanpa lampiran).

**Data dari Flutter:**

| Field | Tipe | Wajib | Keterangan |
|---|---|---|---|
| `type` | string | Ya | `cuti` atau `izin`. |
| `start_date` | string (`YYYY-MM-DD`) | Ya | |
| `end_date` | string (`YYYY-MM-DD`) | Ya | |
| `reason` | string | Ya | 1–250 karakter, sudah di-trim. |
| `attachment` | file | Tidak | PDF / JPG / JPEG / PNG, maks 5 MB. |

**Validasi backend:**

- Token valid; role `pekerja` atau `manager`.
- `type` hanya `cuti` atau `izin`.
- `start_date` ≥ hari ini (menurut server); `end_date` ≥ `start_date`. **Wajib dicek di server** walaupun aplikasi sudah mengecek.
- `reason` wajib, maksimal 250 karakter.
- `attachment` jika ada: tipe file benar-benar PDF/JPEG/PNG (cek isi file, bukan hanya ekstensi), maks 5 MB (5.242.880 byte).
- Aturan berikut **hanya jika sudah diputuskan** tim (Q8): sisa kuota cuti, tumpang tindih dengan pengajuan lain, hari libur tidak dihitung, wajib lampiran untuk jenis tertentu, batas pengajuan mundur (tanggal lampau).

**Data yang diterima Flutter:** objek pengajuan.

| Field | Tipe | Keterangan |
|---|---|---|
| `id` | integer | |
| `type` | string | `cuti` / `izin` |
| `type_label` | string | "Cuti" / "Izin" |
| `start_date`, `end_date` | string (`YYYY-MM-DD`) | |
| `duration_days` | integer | Jumlah hari menurut aturan server. |
| `reason` | string | |
| `attachment_url` | string atau `null` | URL lampiran. |
| `attachment_name` | string atau `null` | Nama file asli. |
| `status` | string | Misalnya `menunggu`, `disetujui`, `ditolak`, `dibatalkan` (nilai pasti menunggu Q10). |
| `status_label` | string | Teks siap tampil. |
| `reviewer_name` | string atau `null` | Nama penyetuju, jika sudah diproses. |
| `review_note` | string atau `null` | Catatan persetujuan/penolakan. |
| `created_at` | string (ISO 8601) | |
| `reviewed_at` | string (ISO 8601) atau `null` | |

**Contoh request (multipart):**

```
POST /api/leave-requests
Authorization: Bearer 1|xYz...
Accept: application/json
Content-Type: multipart/form-data; boundary=----X

type=cuti
start_date=2026-12-21
end_date=2026-12-23
reason=Acara keluarga di luar kota.
attachment=<file: undangan.pdf, application/pdf>   (opsional)
```

**Contoh response 201:**

```json
{
  "status": "success",
  "message": "Pengajuan berhasil dikirim.",
  "data": {
    "id": 57,
    "type": "cuti",
    "type_label": "Cuti",
    "start_date": "2026-12-21",
    "end_date": "2026-12-23",
    "duration_days": 3,
    "reason": "Acara keluarga di luar kota.",
    "attachment_url": "https://api.contoh.com/storage/lampiran/57.pdf",
    "attachment_name": "undangan.pdf",
    "status": "menunggu",
    "status_label": "Menunggu persetujuan",
    "reviewer_name": null,
    "review_note": null,
    "created_at": "2026-12-12T09:15:00+07:00",
    "reviewed_at": null
  }
}
```

**Contoh response 422:**

```json
{
  "status": "error",
  "message": "Data pengajuan belum valid.",
  "errors": { "end_date": ["Tanggal selesai tidak boleh sebelum tanggal mulai."] }
}
```

#### F2. Daftar pengajuan saya — *UI belum dibuat*

- **Method / endpoint:** `GET /api/leave-requests?status=menunggu&page=1&per_page=20`
- **Role:** `pekerja`, `manager` (hanya pengajuan milik sendiri).
- **Query opsional:** `status`, `type`, `page`, `per_page`.
- **Response:** daftar objek pengajuan (F1), terbaru di atas, dengan `meta`.
- Catatan: desain halaman Pengajuan sudah merencanakan daftar "Pengajuan saya" dengan status Menunggu / Disetujui / Ditolak, tetapi baru akan dibuat setelah API ini tersedia.

#### F3. Detail pengajuan — *UI belum dibuat*

- **Method / endpoint:** `GET /api/leave-requests/{id}`
- **Role:** pemilik pengajuan. (Akses penyetuju diatur di G2.)
- **Response:** satu objek pengajuan (F1). 404 jika bukan milik pengguna atau tidak ada.

#### F4. Batalkan pengajuan — *menunggu keputusan bisnis*

- **Usulan:** `POST /api/leave-requests/{id}/cancel`
- **Role:** pemilik pengajuan.
- **Tidak ada tombol batal di aplikasi saat ini.** Buat hanya jika tim memutuskan pembatalan diperbolehkan, dan pada status apa (misalnya hanya saat masih `menunggu`) (Q11).

### G. Persetujuan oleh Manager

**Status: menunggu keputusan bisnis. UI belum dibuat.**

Dashboard Manager saat ini hanya menampilkan informasi "Persetujuan belum tersedia — Pengajuan cuti, izin, dan lembur tim akan tampil di sini setelah …". Belum ada daftar, tombol setuju, atau tombol tolak.

Sebelum API dibuat, tim perlu memutuskan (Q13):

- Siapa "tim" seorang manager: bagaimana relasi atasan–bawahan ditentukan.
- Pengajuan apa saja yang disetujui manager (cuti, izin, lembur, koreksi presensi).
- Apakah ada tahapan bertingkat (misalnya pengawas dulu, baru manager).
- Apakah catatan wajib saat menolak.

Jika keputusannya sudah ada, usulan endpoint:

| # | Method | Endpoint | Tujuan | Role |
|---|---|---|---|---|
| G1 | GET | `/api/approvals/leave-requests?status=menunggu&page=1` | Daftar pengajuan anggota tim | `manager` |
| G2 | GET | `/api/approvals/leave-requests/{id}` | Detail pengajuan anggota tim | `manager` |
| G3 | POST | `/api/approvals/leave-requests/{id}/approve` | Menyetujui | `manager` |
| G4 | POST | `/api/approvals/leave-requests/{id}/reject` | Menolak | `manager` |

- **Data G3 / G4 dari Flutter (JSON):** `note` (string, opsional untuk setuju; wajib atau tidak untuk tolak menunggu Q13; maks 250 karakter).
- **Item G1/G2:** objek pengajuan (F1) ditambah data pemohon: `employee.id`, `employee.name`, `employee.nopek`, `employee.position`, `employee.profile_photo`.
- **Validasi backend:** pengajuan milik anggota tim manager tersebut (jika tidak → 403/404); status masih `menunggu` (jika sudah diproses → 409); manager tidak boleh menyetujui pengajuannya sendiri.
- **Response G3/G4:** objek pengajuan terbaru (status, `reviewer_name`, `review_note`, `reviewed_at`).

### H. Validasi oleh Pengawas

**Status: belum dapat ditentukan.**

- Tab **Validasi** milik Pengawas saat ini hanya halaman informasi: "Fitur validasi tim belum tersedia. Informasi pengajuan dan proses validasi akan ditampilkan setelah alur kerja serta kewenangan Pengawas ditetapkan dan terhubung ke server." (`lib/features/approval/views/approval_page.dart`)
- Aplikasi **tidak** mengasumsikan Pengawas boleh menyetujui pengajuan, mengajukan cuti/izin, atau mengubah data siapa pun.
- **Tidak ada API Pengawas yang perlu dibuat sekarang.** Setelah kewenangan ditetapkan (Q14), kami akan menyusun kebutuhannya bersama.

### I. Notifikasi

Ikon lonceng ada di semua halaman utama. Lonceng membuka halaman Notifikasi (`lib/features/notifications/views/notifications_page.dart`). Halaman ini **sudah punya tampilan lengkap** tetapi belum menerima data, sehingga selalu tampil "Belum ada notifikasi".

Yang sudah ada di UI:

- Daftar notifikasi dengan judul, pesan, waktu, kategori (**Presensi**, **Pengajuan**, **Informasi**), dan tanda "Belum dibaca".
- Teks "*N* belum dibaca" / "Semua sudah dibaca".
- Tombol **Tandai semua dibaca**.
- Menu per item: **Tandai sudah dibaca** dan **Hapus**.
- Ikon lonceng **tidak** menampilkan badge jumlah belum dibaca.

Model di Flutter (`lib/features/notifications/models/notification_item.dart`): `id` (string), `title`, `message`, `createdAt`, `category` (`attendance` / `request` / `system`), `isRead`.

Kejadian apa yang memicu notifikasi (misalnya pengajuan disetujui/ditolak, pengingat absen) **belum ditentukan** (Q15).

#### I1. Daftar notifikasi

- **Method / endpoint:** `GET /api/notifications?page=1&per_page=20`
- **Role:** semua role (notifikasi milik sendiri).

**Data yang diterima Flutter (per item):**

| Field | Tipe | Keterangan |
|---|---|---|
| `id` | string | Kirim sebagai string (UUID atau angka dalam string). |
| `title` | string | |
| `message` | string | |
| `category` | string | `attendance`, `request`, atau `system`. |
| `is_read` | boolean | |
| `created_at` | string (ISO 8601) | |

`meta` pagination ditambah `meta.unread_count` (integer), dipakai untuk teks "*N* belum dibaca".

```json
{
  "status": "success",
  "message": "Data berhasil diambil",
  "data": [
    {
      "id": "9b1f2c",
      "title": "Pengajuan disetujui",
      "message": "Pengajuan cuti 21–23 Desember 2026 telah disetujui.",
      "category": "request",
      "is_read": false,
      "created_at": "2026-12-12T10:02:00+07:00"
    }
  ],
  "meta": { "current_page": 1, "per_page": 20, "total": 1, "last_page": 1, "unread_count": 1 }
}
```

#### I2. Tandai satu notifikasi dibaca

- `POST /api/notifications/{id}/read` — semua role, hanya notifikasi milik sendiri (404 jika bukan).
- Response: objek notifikasi terbaru.

#### I3. Tandai semua dibaca

- `POST /api/notifications/read-all` — semua role.
- Response: `{ "status": "success", "data": { "unread_count": 0 } }`

#### I4. Hapus notifikasi

- `DELETE /api/notifications/{id}` — semua role, hanya milik sendiri.
- Response 200: `{ "status": "success", "message": "Notifikasi dihapus." }`
- Jika tim memutuskan notifikasi tidak boleh dihapus, kabari kami agar menu "Hapus" dihilangkan dari aplikasi.

#### I5. Jumlah belum dibaca — *opsional*

- `GET /api/notifications/unread-count` → `{ "data": { "unread_count": 3 } }`
- Hanya diperlukan jika nanti ikon lonceng diberi badge. Saat ini **belum dibutuhkan**; `meta.unread_count` di I1 sudah cukup.

---

## 5. Mapping halaman ke API

| Role | Halaman | Data yang dibutuhkan | API |
|---|---|---|---|
| Semua | Splash (buka aplikasi) | Validasi token tersimpan, data user terbaru | A2 `GET /me` |
| Semua | Login | Email, password → token dan data user | A1 `POST /login` |
| Pekerja | Dashboard | Header (nama, jabatan, NOPEK, foto) | Objek User (A1/A2) |
| Pekerja | Dashboard | Presensi hari ini (status, jam masuk/pulang) | C1 `GET /attendance/today` |
| Pekerja | Dashboard | Ringkasan Kehadiran (rasio, sisa cuti, lembur, absensi terakhir) | E1 `GET /dashboard/summary` (lembur: Q9) |
| Pekerja | Dashboard | Aktivitas Terbaru | D2 `GET /attendance/history?per_page=5` |
| Pekerja | Presensi | Status hari ini; kirim GPS + foto masuk/pulang | C1, C2 `POST /attendance/check-in`, C3 `POST /attendance/check-out` |
| Pekerja | Riwayat | Ringkasan 6 kategori dan daftar presensi per Minggu/Bulan/Tahun | D1 `GET /attendance/summary`, D2 `GET /attendance/history` |
| Pekerja | Pengajuan | Kirim cuti/izin (+ lampiran opsional) | F1 `POST /leave-requests` |
| Pekerja | Pengajuan (nanti) | Daftar dan status pengajuan saya | F2, F3 (F4 menunggu Q11) |
| Manager | Dashboard | Header, Presensi hari ini | Objek User, C1 |
| Manager | Dashboard | Persetujuan tim (saat ini hanya informasi) | Belum ada — G1 setelah Q13 |
| Manager | Presensi | Sama dengan Pekerja | C1, C2, C3 |
| Manager | Pengajuan | Kirim cuti/izin pribadi | F1 (F2, F3 nanti) |
| Manager | Persetujuan (belum ada halaman) | Daftar, detail, setujui, tolak pengajuan tim | G1–G4 setelah Q13 |
| Manager | Riwayat | Sama dengan Pekerja | D1, D2 |
| Pengawas | Dashboard | Header, Presensi hari ini | Objek User, C1 |
| Pengawas | Presensi | Sama dengan Pekerja | C1, C2, C3 |
| Pengawas | Validasi | Hanya informasi "belum tersedia" | Belum ada — menunggu Q14 |
| Pengawas | Riwayat | Sama dengan Pekerja | D1, D2 |
| Semua | Profil | Foto, nama, role, email, nomor HP, NOPEK, jabatan; Keluar | Objek User (A1/A2), A3 `POST /logout` |
| Semua | Notifikasi | Daftar, belum dibaca, tandai dibaca, hapus | I1–I4 (I5 opsional) |

---

## 6. Pengelompokan kebutuhan

### 6.1 Sudah tersedia di UI dan memerlukan API

- Presensi hari ini — C1
- Absen masuk dan absen pulang dengan GPS + foto — C2, C3
- Ringkasan riwayat (6 kategori) — D1
- Daftar riwayat presensi — D2 (baris daftarnya belum didesain; kebutuhan data minimum sudah jelas)
- Ringkasan Kehadiran dashboard Pekerja (rasio, sisa cuti, absensi terakhir) — E1
- Aktivitas Terbaru — memakai D2
- Kirim pengajuan cuti/izin dengan lampiran — F1
- Notifikasi: daftar, tandai dibaca, tandai semua, hapus — I1–I4

### 6.2 Sudah tersedia di Flutter tetapi belum memiliki backend

Kode Flutter-nya sudah ada, tinggal disambungkan:

- Pengambilan GPS (lat, lng, akurasi, waktu) dan foto wajah kamera depan — `attendance_capture_service.dart`
- Validasi form pengajuan (jenis, tanggal, alasan ≤ 250, lampiran PDF/JPG/PNG ≤ 5 MB) — `submission_page.dart`
- Model notifikasi dan aksi baca/hapus — `notification_item.dart`, `notifications_page.dart`
- Perhitungan rentang Minggu/Bulan/Tahun — `history_period.dart`
- Keadaan memuat / gagal / coba lagi di Riwayat, Ringkasan, Aktivitas, Notifikasi (sudah siap menerima data API)

### 6.3 Memerlukan tambahan field atau struktur database (perlu dicek tim backend)

Kami tidak mengetahui struktur database pastinya. Mohon pastikan data berikut **dapat disimpan dan dikembalikan**:

- Presensi: koordinat, **akurasi GPS**, **path foto wajah** untuk masuk dan pulang, waktu server, dan waktu perangkat (`photo_taken_at`, `location_recorded_at`).
- User: `phone_number`, `nopek` (string), `position`, `profile_photo` (URL yang bisa diakses).
- Sisa cuti tahunan per pengguna (untuk E1).
- Pengajuan: jenis, rentang tanggal, alasan, lampiran (file + nama asli), status, penyetuju, catatan, waktu diproses.
- **Relasi atasan–bawahan** (siapa tim seorang manager/pengawas). Catatan audit sebelumnya pada dump database (`Patra.sql`) menyebut kolom role berupa teks bebas tanpa relasi tim. Mohon dikonfirmasi.
- Notifikasi: penerima, judul, pesan, kategori, status dibaca, waktu.
- Tempat untuk penanda Fake GPS jika fitur itu ditambahkan (Q4).

### 6.4 Memerlukan aturan bisnis dari tim

- Jam kerja, toleransi terlambat, shift malam → menentukan `tepat_waktu`/`terlambat` (Q3)
- Lokasi/radius kerja dan batas akurasi GPS (Q2)
- Penanganan Fake GPS (Q4)
- Rumus rasio kehadiran dan definisi angka ringkasan (Q6, Q7)
- Kuota cuti, tumpang tindih tanggal, hari libur, kewajiban lampiran (Q8)
- Status pengajuan dan pembatalan (Q10, Q11)
- Alur dan kewenangan persetujuan Manager (Q13)

### 6.5 Belum dapat ditentukan

- Validasi oleh Pengawas — kewenangan belum ada (Q14)
- Lembur — tidak ada fitur lembur di aplikasi; dashboard menampilkan "Kosong Sementara" (Q9)
- Pemicu notifikasi (Q15)
- Badge jumlah notifikasi di ikon lonceng (I5, opsional)

---

## 7. Pertanyaan untuk tim backend

| # | Pertanyaan |
|---|---|
| Q1 | Zona waktu resmi presensi apa (WIB?) Apakah semua waktu dari API sudah menyertakan offset? Apakah waktu server dipakai sebagai waktu resmi presensi? |
| Q2 | Apakah presensi dibatasi lokasi/radius tertentu? Jika ya, lokasi mana, berapa meter, dan apakah ada batas akurasi GPS? Apa pesan yang dikembalikan jika di luar area? |
| Q3 | Bagaimana menentukan tepat waktu / terlambat (jam masuk, toleransi)? Apakah ada shift, termasuk yang melewati tengah malam? Apakah pulang sebelum jam kerja selesai diperbolehkan? Daftar nilai `status` presensi yang resmi apa saja? |
| Q4 | Bagaimana kebijakan Fake GPS: ditolak langsung atau ditandai untuk diperiksa? Data apa yang ingin disimpan? (Fitur deteksi di aplikasi masih akan dibuat terpisah.) |
| Q5 | Batas ukuran foto presensi berapa? Foto disimpan berapa lama, dan siapa yang boleh melihatnya? |
| Q6 | Definisi angka ringkasan: apakah Hadir = Tepat Waktu + Terlambat? Apakah akhir pekan/hari libur dihitung? Apakah hari yang belum berjalan dihitung "Tanpa Keterangan"? |
| Q7 | Rasio kehadiran dihitung untuk periode apa (bulan berjalan? tahun berjalan?) dan dengan rumus apa? |
| Q8 | Aturan cuti/izin: kuota cuti tahunan, boleh tumpang tindih atau tidak, hari libur dihitung atau tidak, lampiran wajib untuk kondisi apa, boleh mengajukan tanggal lampau atau tidak? Perlu pilihan jenis cuti (tahunan, sakit, dll.)? |
| Q9 | Apakah fitur lembur akan dibuat untuk aplikasi mobile? Jika tidak, kotak "Lembur" di dashboard akan dihapus. |
| Q10 | Daftar status pengajuan yang resmi apa saja (menunggu, disetujui, ditolak, dibatalkan, …)? |
| Q11 | Apakah pengajuan boleh dibatalkan pemohon? Pada status apa? |
| Q12 | Apakah URL foto profil dan lampiran bisa dibuka langsung (publik/signed URL), atau butuh header token? |
| Q13 | Alur persetujuan Manager: siapa anggota timnya, pengajuan apa saja yang disetujui, ada tahapan bertingkat atau tidak, catatan wajib saat menolak atau tidak? |
| Q14 | Apa kewenangan Pengawas: memvalidasi apa, untuk anggota tim siapa, dan apakah Pengawas juga boleh mengajukan cuti/izin? |
| Q15 | Kejadian apa yang membuat notifikasi (pengajuan diproses, pengingat absen, pengumuman)? Apakah notifikasi boleh dihapus pengguna? Apakah dibutuhkan push notification (FCM), atau cukup daftar di aplikasi? |
| Q16 | `POST /login` di server development mengembalikan HTTP 500, termasuk untuk body kosong. Mohon diperbaiki agar mengembalikan 401/422 dengan `message`. |

---

## 8. Urutan pengerjaan yang disarankan

1. **Perbaiki error 500 pada `POST /login`** (Q16) dan pastikan Objek User sesuai tabel di A1, terutama `nopek` sebagai string.
2. **Presensi:** C1 → C2 → C3. Ini fitur inti dan UI-nya sudah lengkap.
3. **Riwayat:** D1 dan D2 (sekaligus mengisi Aktivitas Terbaru).
4. **Pengajuan:** F1, lalu F2 dan F3.
5. **Dashboard Pekerja:** E1.
6. **Notifikasi:** I1–I4, setelah pemicu notifikasi diputuskan.
7. **Persetujuan Manager (G)** dan **Validasi Pengawas (H)** setelah aturan bisnis Q13 dan Q14 diputuskan.

Jika ada field yang ingin diubah namanya atau formatnya, cukup kabari. Yang penting kedua pihak memakai kontrak yang sama, dan dokumen ini diperbarui.
