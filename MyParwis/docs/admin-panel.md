# Panel Admin MyParwis

> Proyek ini punya dua panel admin:
> - **Filament V3** (web) di `http://127.0.0.1:8001/admin` — untuk operasional berbasis browser.
> - **Panel admin di aplikasi Flutter** — dijelaskan di dokumen ini.
>
> Keduanya memakai database dan model yang sama.

Panel admin Flutter kini terhubung ke API nyata dan memakai bahasa visual yang sama
dengan aplikasi pelanggan: Pure Black AMOLED, Plus Jakarta Sans, liquid glass, aurora
background, dan floating navigation. Tata letaknya mengikuti frame Figma MyParwisID
(node `2-35`) dengan header kustom, sapaan besar, kartu statistik 2×2, menu cepat, dan
ringkasan operasional armada.

## Fitur

| Tab | Isi |
| --- | --- |
| **Dasbor** | Sapaan admin dan tanggal, kartu statistik 2×2 (total armada, total pesanan, menunggu verifikasi, pendapatan terverifikasi), menu cepat, status operasional armada (aktif/perawatan/nonaktif), daftar perlu verifikasi, dan pesanan terbaru. |
| **Armada** | Kelola armada dengan pencarian nama/plat, filter status berhitung, kartu armada bergaya Figma, form tambah/edit lengkap, dan hapus dengan pengamanan riwayat pesanan. Aksi cepat “Tambah Armada” di dasbor langsung membuka form ini. |
| **Pesanan** | Pencarian kode/pelanggan/armada, filter status berhitung, detail pesanan, riwayat pembayaran dan status, serta aksi konfirmasi, mulai perjalanan, selesai, dan pembatalan. |
| **Pembayaran** | Ringkasan status, filter status berhitung, pencarian, pratinjau bukti transfer (bisa diperbesar), detail rekening/pesanan, serta aksi setujui dan tolak dengan alasan. |
| **Pengaturan** | Nama perusahaan, tagline, deskripsi, kontak, alamat, warna aksen, persentase DP, dan rekening bank. Warna aksen langsung memperbarui tema aplikasi setelah disimpan. |

Header admin memakai brand mark MyParwis, tagline “Your Comfort is Our Priority”, pill
**ADMIN**, dan menu hamburger berisi muat ulang data, pengaturan, dan keluar. Urutan
navigasi mengikuti Figma: **Dasbor → Armada → Pesanan → Pembayaran**.

Aksi yang mengubah data otomatis menyegarkan tab lain melalui sinyal refresh bersama,
sehingga dasbor dan daftar pembayaran tidak menampilkan angka lama.

## Desain & animasi

- Kartu statistik menyesuaikan tingginya sendiri dan disusun dalam `IntrinsicHeight`,
  sehingga tidak lagi mengalami bottom overflow pada “Ringkasan operasional” di layar
  sempit (diuji pada lebar 430 px).
- `AdminReveal` memberi animasi fade + slide bertahap pada setiap seksi dasbor, kartu
  armada, pesanan, pembayaran, dan seksi pengaturan.
- Nilai statistik memakai `AnimatedSwitcher`, bar operasional tumbuh dengan
  `TweenAnimationBuilder`, tombol menu cepat memberi efek tekan (`AnimatedScale`), dan
  perpindahan tab memakai transisi fade/slide halus.
- Status armada memakai warna konsisten: hijau **aktif**, kuning **perawatan**, merah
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
| `GET` | `/api/admin/buses` | Daftar armada |
| `POST` | `/api/admin/buses` | Tambah armada |
| `PUT` | `/api/admin/buses/{id}` | Ubah armada |
| `DELETE` | `/api/admin/buses/{id}` | Hapus armada (ditolak bila punya pesanan) |
| `GET` | `/api/admin/settings` | Baca pengaturan aplikasi |
| `PUT` | `/api/admin/settings` | Simpan pengaturan aplikasi |

## Screenshots

| Dasbor | Ringkasan operasional |
| --- | --- |
| ![Dasbor](screenshots/admin-dashboard.png) | ![Ringkasan operasional](screenshots/admin-dashboard-operational.png) |

| Menu header | Armada |
| --- | --- |
| ![Menu header](screenshots/admin-menu.png) | ![Armada](screenshots/admin-buses.png) |

| Form armada | Pesanan |
| --- | --- |
| ![Form armada](screenshots/admin-bus-form.png) | ![Pesanan](screenshots/admin-bookings.png) |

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

- `backend`: `php artisan test --compact` — **32 test lulus / 139 assertion** (termasuk
  12 test admin: otorisasi, dasbor, pesanan, pembayaran, armada, dan pengaturan).
- `flutter analyze` — **0 error / 0 warning** (5 info lama di luar perubahan panel admin).
- `flutter test` — **3 test lulus**, termasuk test anti-overflow kartu statistik pada
  lebar 430 px.
- `flutter build web` — sukses.
- E2E Chrome 430×932 — login admin, keempat tab, ringkasan operasional, menu header,
  detail pesanan (dikonfirmasi & menunggu), verifikasi pembayaran, aksi cepat tambah
  armada, dan pengaturan berhasil tanpa error runtime maupun overflow terlihat.

## Catatan pengembangan

- Bukti pembayaran dan foto armada disajikan dari `/storage/*`. Router dev
  `backend/server.php` menambahkan header CORS agar gambar dapat dimuat oleh CanvasKit
  di Flutter Web. Pada web server produksi, tambahkan header yang sama untuk `/storage/*`.
- Gambar bukti pada data demo dibuat sebagai **simulasi** dan diberi watermark agar tidak
  disalahartikan sebagai bukti transfer sebenarnya.

## File utama

| File | Kegunaan |
| --- | --- |
| `lib/features/admin/admin_dashboard_page.dart` | Shell admin, header kustom, menu, transisi tab, floating nav 4 tab |
| `lib/features/admin/admin_overview_tab.dart` | Dasbor Figma-like, statistik 2×2, menu cepat, status operasional |
| `lib/features/admin/widgets/admin_widgets.dart` | Komponen admin: `AdminReveal`, `AdminStatCard`, `AdminSegmentedBar`, pill, filter, dan state kosong/error |
| `lib/features/admin/admin_buses_page.dart` | Tab armada, filter berhitung, dan form CRUD |
| `lib/features/admin/admin_bookings_page.dart` | Tab pesanan dan sheet detail/aksi |
| `lib/features/admin/admin_payments_page.dart` | Tab pembayaran dan verifikasi bukti |
| `lib/features/admin/admin_settings_page.dart` | Form pengaturan aplikasi dengan animasi seksi |
| `lib/services/admin_service.dart` | Klien seluruh endpoint admin |
| `lib/models/admin.dart` | Model dasbor, pembayaran, dan pengaturan admin |
| `lib/core/utils/formatters.dart` | Format rupiah compact dan tanggal panjang berhari |
| `backend/app/Http/Controllers/Api/AdminController.php` | Implementasi endpoint admin |
| `backend/app/Http/Middleware/EnsureUserIsAdmin.php` | Otorisasi khusus admin |
| `backend/tests/Feature/AdminApiTest.php` | Test fitur admin |
