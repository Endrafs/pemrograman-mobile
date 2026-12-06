# MyParwis — Aplikasi Flutter

Aplikasi pelanggan MyParwis untuk penyewaan bus pariwisata. Kode ini adalah bagian Flutter dari proyek MyParwis; dokumentasi lengkap, cara menjalankan backend, akun demo, dan tangkapan layar ada di [`../README.md`](../README.md).

## Ringkasan

- Flutter 3.24.3 / Dart 3.5.3.
- Tema Pure Black AMOLED dengan aksen dinamis dari panel admin.
- Splash, login, registrasi, beranda, katalog armada, detail armada, profil.
- Booking: form tanggal/tujuan, cek ketersediaan, buat pesanan, detail + instruksi transfer.
- Pembayaran: unggah bukti DP/pelunasan, riwayat pembayaran, timeline status, pembatalan.
- REST API Laravel + Sanctum di `../backend`.

## Stage 3: UI/UX Improvements (Selesai)

### Fitur Admin Panel
- **AdminLoginPage** - Login screen dengan glassmorphism
- **AdminDashboardPage** - Dasbor bergaya Figma dengan header kustom, kartu statistik 2×2, menu cepat, status operasional armada, dan animasi bertahap
- **AdminBookingsPage** - Daftar pesanan dengan filter status
- **AdminPaymentsPage** - Daftar pembayaran menunggu verifikasi
- **AdminBusesPage** - Manajemen armada dengan form tambah
- **AdminSettingsPage** - Pengaturan aplikasi

### Perbaikan UI/UX
- **Glassmorphism containers** dengan LiquidGlassClipper di seluruh aplikasi
- **FloatingNavBar** dengan bottom navigation untuk admin
- **Role-based routing** - Admin ke dashboard, customer ke main shell
- **Pure Black AMOLED dark mode** throughout
- **Plus Jakarta Sans** font family
- **Aksen warna configurable** dari admin panel (default: `#7C3AED`)
- **Removed plateNumber** dari Bus model dan semua referensi UI

### Status Build
- ✅ `flutter analyze` - 0 errors, info-only issues
- ✅ `flutter test` - All tests pass
- ✅ `flutter build web` - Success

### Akun Demo
- `admin@myparwis.test` / `password` - Admin panel
- `rian@myparwis.test` / `password` - Customer app

### Menjalankan di HP Fisik

Saat pertama dibuka, aplikasi otomatis mencari server yang aktif:
`http://127.0.0.1:8000/api` (HP fisik via USB/`adb reverse`) lalu
`http://10.0.2.2:8000/api` (emulator). Bila tidak ada yang terjangkau, aplikasi
tetap masuk ke halaman login dengan cepat dan menampilkan alamat server aktif.

1. **USB (paling mudah)** — jalankan `./run_phone.sh`. Skrip otomatis memasang
   `adb reverse tcp:8000 tcp:8000` dan memakai `http://127.0.0.1:8000/api` dari
   dalam HP. Backend tetap harus berjalan.
2. **Wi-Fi** — pastikan HP dan komputer satu jaringan, lalu buka halaman login →
   **Ubah server** → isi `http://<IP-komputer>:8000/api` (contoh
   `http://192.168.0.9:8000/api`). Alamat tersimpan dan dipakai pada peluncuran
   berikutnya.

Untuk mode Wi-Fi, izinkan port `8000` di firewall komputer. Untuk emulator,
aplikasi akan otomatis mencoba `10.0.2.2`; alamat itu juga tersedia sebagai
tombol pintasan di dialog **Ubah server**.

### Screenshot Tiles (12 tiles)
1. app-splash
2. app-login
3. app-home
4. app-fleet
5. app-booking-form
6. app-booking-detail
7. app-booking-waiting
8. app-booking-paid
9. admin-dashboard
10. admin-bookings
11. admin-payments
12. admin-settings

> Galeri UI terbaru (liquid glass + floating navigation): [`docs/ui-refresh.md`](docs/ui-refresh.md)
>
> Panel admin (dasbor, pesanan, pembayaran, armada, pengaturan): [`docs/admin-panel.md`](docs/admin-panel.md)

## Menjalankan

```bash
flutter pub get
flutter run -d chrome
```

Untuk emulator Android gunakan `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api`.

## Struktur `lib/`

```
lib/
├── core/        # konfigurasi API, HTTP client (JSON + multipart), token, tema, util
├── models/      # AppUser, AppSettings, Bus, Destination, Booking, Payment
├── services/    # auth, settings, bus, booking
├── state/       # AppState (Provider) + notifier perubahan booking
├── features/    # Fitur lengkap: auth, bookings, buses, home, profile, shell, admin
└── shared/    # widget umum: bus_card, bus_photo_view, brand_mark, empty_state
```
