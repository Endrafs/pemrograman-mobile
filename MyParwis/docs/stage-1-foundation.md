# Tahap 1 — Fondasi MyParwis

Dokumen ini merangkum lingkup, keputusan teknis, dan hasil verifikasi Tahap 1. Tahap 1 berfokus pada fondasi yang dapat dijalankan end-to-end: database, API, panel admin, autentikasi, pengaturan brand/tema, dan katalog armada.

## 1. Lingkup yang diselesaikan

### Backend (Laravel + Filament)

- Laravel 13.44.1, PHP 8.3, Sanctum, Filament 5.2.
- MySQL 8.4.5 portable pada `127.0.0.1:3307` (skrip di `backend/.mysql/`).
- Skema database:
  - `users` (+ `phone`, `role`, `avatar_path`)
  - `buses`, `bus_photos`
  - `destinations`
  - `bookings`, `payments`, `booking_status_histories`
  - `app_settings`
  - tabel bawaan Laravel: cache, jobs, personal access tokens, sessions.
- Seeder: admin, pelanggan demo, 4 armada (Rangers, Amethyst, Angelina, Angelonia), 6 tujuan, pengaturan aplikasi.
- REST API:
  - `GET /api/settings`
  - `GET /api/buses`, `GET /api/buses/{id}`
  - `GET /api/destinations`
  - `POST /api/register`, `POST /api/login`
  - `GET /api/me`, `POST /api/logout` (Sanctum).
- Panel admin `/admin`:
  - Login khusus admin (`canAccessPanel` berbasis role).
  - Brand MyParwis, logo SVG, tema gelap default, aksen violet.
  - Resource Armada: CRUD, unggah banyak foto, foto utama, fasilitas, tarif, status.
  - Resource Tujuan: CRUD, biaya tambahan, status aktif.
  - Pengaturan Aplikasi: identitas, logo/hero, kontak, warna aksen (color picker), DP %, rekening bank. Hanya satu record.
- CORS terbuka untuk pengembangan aplikasi mobile/web.
- Penyimpanan file publik (`storage:link`) untuk logo, hero, dan foto bus.

### Flutter (Android/web)

- Flutter 3.24.3 / Dart 3.5.3, arsitektur MVP ringan dengan `provider`.
- Tema Pure Black AMOLED + font Plus Jakarta Sans.
- Splash dengan pemulihan sesi dan pengambilan pengaturan.
- Login & registrasi dengan validasi, pesan error API, dan penyimpanan token di `shared_preferences`.
- Beranda: sapaan pengguna, pencarian, hero brand, tujuan populer, armada pilihan.
- Daftar armada: pencarian (debounce), filter kategori, pull-to-refresh, empty/error state.
- Detail armada: foto, fasilitas, deskripsi, ketentuan DP/pelunasan, tombol pesan (placeholder tahap 2).
- Profil: data akun, warna aksen aktif, DP standar, kontak, tentang aplikasi, logout dengan konfirmasi.
- Bottom navigation: Beranda, Armada, Pesanan, Profil.
- Warna aksen aplikasi mengikuti `app_settings.accent_color` dari API.

## 2. Keputusan teknis

| Topik | Keputusan |
| --- | --- |
| Admin | Panel web Laravel + Filament, terpisah dari aplikasi pelanggan |
| Database | MySQL 8.4.5 portable, port 3307, DB/user `myparwis` |
| Auth | Sanctum personal access token (Bearer) |
| State | `ChangeNotifier` + `provider`, service layer terpisah |
| HTTP | `http` client dengan timeout, normalisasi error |
| Tema | Pure black + aksen dinamis dari admin |
| Font | Plus Jakarta Sans, dibundel di `assets/fonts/` |
| Base URL | Web/desktop `127.0.0.1:8000`, emulator Android `10.0.2.2:8000`, override `--dart-define=API_BASE_URL` |
| Pembayaran (rencana) | DP + pelunasan, verifikasi manual admin |

## 3. Struktur data inti

### Booking

Kolom penting: `code`, `user_id`, `bus_id`, `destination_id`, `start_date`, `end_date`, `days`, `unit_price`, `destination_fee`, `total_price`, `dp_percentage`, `dp_amount`, `remaining_amount`, `status`.

Status yang direncanakan:

```
pending → waiting_verification → confirmed → on_trip → completed
                                                   ↘ cancelled
```

Status yang memblokir ketersediaan armada: `pending`, `waiting_verification`, `confirmed`, `on_trip`.

### Payment

- Tipe: `dp`, `settlement`.
- Status: `unverified`, `approved`, `rejected`.
- Menyimpan `proof_path`, `verified_by`, `verified_at`, `note`.

Skema ini sudah dimigrasikan dan diuji, tetapi UI/endpoint booking belum dibuat pada Tahap 1.

## 4. Verifikasi

| Pemeriksaan | Hasil |
| --- | --- |
| `php artisan test` | 10 test, 37 assertion lulus |
| `flutter analyze` | Tidak ada issue |
| `flutter test` | 2 test lulus |
| `flutter build web --release` | Berhasil |
| Login API pelanggan (`rian@myparwis.test`) | Berhasil, token dikembalikan |
| Login admin + dashboard + tabel armada | Berhasil (diverifikasi via Chrome headless) |
| Alur aplikasi login → beranda → armada → detail → profil | Berhasil (screenshot di `docs/screenshots/`) |

## 5. Batasan yang diketahui

- Belum ada emulator Android pada mesin pengembangan; UI diverifikasi di Chrome dengan ukuran viewport 430×932. Build APK menunggu lisensi Android SDK.
- Foto armada belum diunggah; aplikasi menampilkan placeholder gradien. Admin dapat mengunggah foto melalui panel.
- Fitur booking, pembayaran, unggah bukti transfer, dan verifikasi admin belum aktif.
- Notifikasi push, reset password, dan edit profil belum dibuat.
- Panel admin saat ini berisi modul master data dan pengaturan; statistik dasbor dan modul booking menyusul.

## 6. Langkah berikutnya (Tahap 2)

1. Endpoint ketersediaan armada berdasarkan rentang tanggal.
2. Endpoint pembuatan booking + perhitungan DP/pelunasan otomatis.
3. Form booking di Flutter (tanggal, tujuan, titik jemput, catatan).
4. Halaman detail pesanan dan instruksi pembayaran.
5. Unggah bukti transfer DP/pelunasan.
6. Resource Filament untuk booking dan verifikasi pembayaran.
7. Riwayat pesanan pelanggan dengan status real-time.
