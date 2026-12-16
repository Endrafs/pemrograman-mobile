# Panel Admin MyParwis

> Proyek ini punya dua panel admin:
> - **Filament V3** (web) di <http://MyParwis/admin> — untuk operasional berbasis browser.
>   Jalankan `bash backend/admin.sh` (sekali akan meminta sudo untuk port 80 dan
>   alias host), atau `PORT=8001 bash backend/dev.sh` sebagai fallback.
> - **Panel admin di aplikasi Flutter** — dijelaskan di dokumen ini.
>
> Keduanya memakai database dan model yang sama.

Panel admin Flutter kini terhubung ke API nyata dan memakai bahasa visual yang sama
dengan aplikasi pelanggan: Pure Black AMOLED, Plus Jakarta Sans, liquid glass, aurora
background, dan floating navigation. Tata letaknya mengikuti frame Figma MyParwisID
(node `2-35`) dengan header kustom, sapaan besar, kartu statistik 2×2, menu cepat, dan
ringkasan operasional PO Bus.

## Fitur

| Tab | Isi |
| --- | --- |
| **Dasbor** | Sapaan admin dan tanggal, kartu statistik 2×2 (total PO Bus, total pesanan, menunggu verifikasi, pendapatan terverifikasi), menu cepat, status operasional PO Bus (aktif/perawatan/nonaktif), daftar perlu verifikasi, dan pesanan terbaru. |
| **PO Bus** | Kelola PO Bus Big Bus/Medium Bus dengan pencarian nama/alamat, filter status dan kategori berhitung, kartu PO Bus bergaya Figma, form lengkap (logo, kontak reservasi, alamat, video, ketentuan), unggah foto, serta hapus dengan pengamanan riwayat pesanan. Aksi cepat “Tambah PO Bus” di dasbor langsung membuka form ini. |
| **Pesanan** | Pencarian kode/pelanggan/PO Bus, filter status berhitung, detail pesanan, riwayat pembayaran dan status, serta aksi konfirmasi, mulai perjalanan, selesai, dan pembatalan. |
| **Pembayaran** | Ringkasan status, filter status berhitung, pencarian, pratinjau bukti transfer (bisa diperbesar), detail rekening/pesanan, serta aksi setujui dan tolak dengan alasan. |
| **Pengaturan** | Nama perusahaan, tagline, deskripsi, kontak, alamat, warna aksen, persentase DP, dan rekening bank. Warna aksen langsung memperbarui tema aplikasi setelah disimpan. |

Header admin memakai brand mark MyParwis, tagline “Your Comfort is Our Priority”, pill
**ADMIN**, dan menu hamburger berisi muat ulang data, pengaturan, dan keluar. Urutan
navigasi mengikuti Figma: **Dasbor → PO Bus → Pesanan → Pembayaran**.

Aksi yang mengubah data otomatis menyegarkan tab lain melalui sinyal refresh bersama,
sehingga dasbor dan daftar pembayaran tidak menampilkan angka lama.

## Desain & animasi

- Kartu statistik menyesuaikan tingginya sendiri dan disusun dalam `IntrinsicHeight`,
  sehingga tidak lagi mengalami bottom overflow pada “Ringkasan operasional” di layar
  sempit (diuji pada lebar 430 px).
- `AdminReveal` memberi animasi fade + slide bertahap pada setiap seksi dasbor, kartu
  PO Bus, pesanan, pembayaran, dan seksi pengaturan.
- Nilai statistik memakai `AnimatedSwitcher`, bar operasional tumbuh dengan
  `TweenAnimationBuilder`, tombol menu cepat memberi efek tekan (`AnimatedScale`), dan
  perpindahan tab memakai transisi fade/slide halus.
- Status PO Bus memakai warna konsisten: hijau **aktif**, kuning **perawatan**, merah
  **nonaktif**. Tombol “Periksa” pada daftar verifikasi memakai warna aksen.

## API Admin

Semua endpoint berada di bawah `auth:sanctum` dan middleware `EnsureUserIsAdmin`
(mengembalikan `403` untuk pelanggan).

| Method | Endpoint | Kegunaan |
| --- | --- | --- |
| `GET` | `/api/admin/dashboard` | Statistik (termasuk `maintenance_buses` dan `inactive_buses`), pesanan terbaru, pembayaran tertunda |
| `GET` | `/api/admin/bookings` | Daftar seluruh pesanan (`status`, `search`) |
| `GET` | `/api/admin/bookings/{code}` | Detail pesanan |
| `POST` | `/api/admin/bookings/{code}/confirm` | Konfirmasi pesanan |
| `POST` | `/api/admin/bookings/{code}/start-trip` | Mulai perjalanan |
| `POST` | `/api/admin/bookings/{code}/complete` | Selesaikan perjalanan |
| `POST` | `/api/admin/bookings/{code}/cancel` | Batalkan pesanan (`note` opsional) |
| `GET` | `/api/admin/payments` | Daftar pembayaran (`status`, `type`, `search`) |
| `POST` | `/api/admin/payments/{id}/approve` | Setujui pembayaran |
| `POST` | `/api/admin/payments/{id}/reject` | Tolak pembayaran (`note` wajib) |
| `GET` | `/api/admin/buses` | Daftar PO Bus |
| `POST` | `/api/admin/buses` | Tambah PO Bus |
| `PUT` | `/api/admin/buses/{id}` | Ubah PO Bus |
| `DELETE` | `/api/admin/buses/{id}` | Hapus PO Bus (ditolak bila punya pesanan) |
| `POST` | `/api/admin/buses/{id}/photos` | Unggah foto PO Bus |
| `DELETE` | `/api/admin/buses/{id}/photos/{photo}` | Hapus foto PO Bus |
| `POST` | `/api/admin/buses/{id}/photos/{photo}/primary` | Jadikan foto utama |
| `POST` | `/api/admin/buses/{id}/video` | Unggah video MP4/WebM (maks. 50 MB) |
| `DELETE` | `/api/admin/buses/{id}/video` | Hapus video PO Bus |
| `POST` | `/api/admin/buses/{id}/logo` | Unggah logo PO Bus (maks. 8 MB) |
| `DELETE` | `/api/admin/buses/{id}/logo` | Hapus logo PO Bus |
| `GET` | `/api/admin/settings` | Baca pengaturan aplikasi |
| `PUT` | `/api/admin/settings` | Simpan pengaturan aplikasi |

## Screenshots

| Dasbor | Ringkasan operasional |
| --- | --- |
| ![Dasbor](screenshots/admin-dashboard.png) | ![Ringkasan operasional](screenshots/admin-dashboard-operational.png) |

| Menu header | PO Bus |
| --- | --- |
| ![Menu header](screenshots/admin-menu.png) | ![PO Bus](screenshots/admin-buses.png) |

| Form PO Bus | Pesanan |
| --- | --- |
| ![Form PO Bus](screenshots/admin-bus-form.png) | ![Pesanan](screenshots/admin-bookings.png) |

| Detail pesanan dikonfirmasi | Detail pesanan menunggu |
| --- | --- |
| ![Detail dikonfirmasi](screenshots/admin-booking-detail.png) | ![Detail menunggu](screenshots/admin-booking-waiting.png) |

| Pembayaran | Verifikasi bukti |
| --- | --- |
| ![Pembayaran](screenshots/admin-payments.png) | ![Verifikasi](screenshots/admin-payment-verify.png) |

| Pengaturan | Pengaturan (pembayaran) |
| --- | --- |
| ![Pengaturan](screenshots/admin-settings.png) | ![Pengaturan pembayaran](screenshots/admin-settings-bottom.png) |

## Verifikasi

- `backend`: `php artisan test` — **45 test lulus / 243 assertion** (termasuk otorisasi, dasbor, pesanan, pembayaran, PO Bus, logo, video, dan pengaturan).
- `api`: `pytest` — **21 test lulus** (REST, GraphQL, dokumentasi OpenAPI/GraphiQL, pembayaran, unggah logo/video, dan URL media yang mengikuti host permintaan).
- `flutter analyze` — **0 error / 0 warning** (hanya info deprecation lama).
- `flutter test` — **24 test lulus**, termasuk test anti-overflow kartu statistik pada
  lebar 430 px.
- `flutter build web` — sukses.
- E2E Chrome 430×932 — login admin, keempat tab, ringkasan operasional, menu header,
  detail pesanan (dikonfirmasi & menunggu), verifikasi pembayaran, aksi cepat tambah
  PO Bus, dan pengaturan berhasil tanpa error runtime maupun overflow terlihat.

## Catatan pengembangan

- Bukti pembayaran, foto, video, dan logo PO Bus disajikan dari `/storage/*`. Router dev
  `backend/server.php` menambahkan header CORS agar gambar dapat dimuat oleh CanvasKit
  di Flutter Web. Pada web server produksi, tambahkan header yang sama untuk `/storage/*`.
- Panel Filament dan FastAPI memakai **satu database MySQL portable** di
  `127.0.0.1:3307`, sehingga PO Bus yang diubah di panel langsung tampil di aplikasi.
  Berkas media juga dipakai bersama lewat bind mount `backend/storage/app/public`.
- Bila `PUBLIC_BASE_URL` masih `localhost`, FastAPI membentuk URL media dari host
  permintaan. Hasilnya, foto/video tetap dapat dibuka dari HP fisik yang mengakses
  `http://IP-LAPTOP:8000` tanpa mengubah konfigurasi.
- Video unggahan disimpan di `bus-videos/` dan hanya ditampilkan sebagai hero bila
  berkasnya benar-benar ada. Tautan Google Drive atau URL `.mp4`/`.webm` langsung
  diunduh otomatis ke `bus-videos/` (Laravel dan FastAPI), sehingga hero berputar
  otomatis tanpa tombol play; tautan halaman lain seperti YouTube dibuka di browser.
- Gambar bukti pada data demo dibuat sebagai **simulasi** dan diberi watermark agar tidak
  disalahartikan sebagai bukti transfer sebenarnya.

## File utama

| File | Kegunaan |
| --- | --- |
| `lib/features/admin/admin_dashboard_page.dart` | Shell admin, header kustom, menu, transisi tab, floating nav 4 tab |
| `lib/features/admin/admin_overview_tab.dart` | Dasbor Figma-like, statistik 2×2, menu cepat, status operasional |
| `lib/features/admin/widgets/admin_widgets.dart` | Komponen admin: `AdminReveal`, `AdminStatCard`, `AdminSegmentedBar`, pill, filter, dan state kosong/error |
| `lib/features/admin/admin_buses_page.dart` | Tab PO Bus, filter status/kategori, form CRUD, logo, foto, dan video |
| `lib/features/admin/admin_bookings_page.dart` | Tab pesanan dan sheet detail/aksi |
| `lib/features/admin/admin_payments_page.dart` | Tab pembayaran dan verifikasi bukti |
| `lib/features/admin/admin_settings_page.dart` | Form pengaturan aplikasi dengan animasi seksi |
| `lib/services/admin_service.dart` | Klien seluruh endpoint admin |
| `lib/models/admin.dart` | Model dasbor, pembayaran, dan pengaturan admin |
| `lib/core/utils/formatters.dart` | Format rupiah compact dan tanggal panjang berhari |
| `backend/app/Http/Controllers/Api/AdminController.php` | Implementasi endpoint admin |
| `backend/app/Http/Middleware/EnsureUserIsAdmin.php` | Otorisasi khusus admin |
| `backend/tests/Feature/AdminApiTest.php` | Test fitur admin |
