# MyParwis — Aplikasi Flutter

Aplikasi pelanggan MyParwis untuk penyewaan bus pariwisata. Dokumentasi cara menjalankan backend, akun demo, tema, dan tangkapan layar ada di README ini serta folder [`docs/`](docs/).

## Ringkasan

- Flutter 3.50.2 / Dart 3.14.
- Tema **Terang / Gelap / Ikuti sistem** dengan 8 preset warna aksen; preferensi disimpan per perangkat.
- Splash, login, registrasi, beranda, katalog armada, detail armada, profil.
- Booking: form tanggal/tujuan, cek ketersediaan, buat pesanan, detail + instruksi transfer.
- Pembayaran: **Midtrans Snap (sandbox)** dengan fallback transfer manual, unggah bukti DP/pelunasan, riwayat pembayaran, timeline status, pembatalan.
- Bukti transfer dari kamera/galeri dikompres di aplikasi (maks. 1600 px) dan diterima backend hingga 8 MB.
- **FastAPI** (REST + GraphQL) sebagai API utama di `api/`, memakai database dan token Sanctum yang sama dengan Laravel.
- **Laravel + Filament V3** sebagai panel admin di `backend/`.

## Stage 3: UI/UX Improvements (Selesai)

### Fitur Admin Panel
- **AdminLoginPage** - Login screen dengan glassmorphism
- **AdminDashboardPage** - Dasbor bergaya Figma dengan header kustom, kartu statistik 2×2, menu cepat, status operasional armada, dan animasi bertahap
- **AdminBookingsPage** - Daftar pesanan dengan filter status
- **AdminPaymentsPage** - Daftar pembayaran menunggu verifikasi
- **AdminBusesPage** - Manajemen armada dengan form tambah/edit, termasuk unggah beberapa foto bus (foto pertama otomatis menjadi foto utama)
- **AdminSettingsPage** - Pengaturan aplikasi

### Perbaikan UI/UX
- **Glassmorphism containers** dengan LiquidGlassClipper di seluruh aplikasi
- **FloatingNavBar** dengan bottom navigation untuk admin
- **Role-based routing** - Admin ke dashboard, customer ke main shell
- **Mode Terang & Gelap** (default gelap/AMOLED) plus opsi **Ikuti sistem**
- **Plus Jakarta Sans** font family
- **Aksen warna** default dari admin panel (`#7C3AED`), bisa diganti per perangkat
- **Removed plateNumber** dari Bus model dan semua referensi UI

### Tema & Warna

Buka **Profil → Tema & warna** (atau **Admin → Pengaturan → Tema & warna**):

- **Mode tampilan**: Terang, Gelap, atau Ikuti sistem.
- **8 preset aksen**: Violet, Biru, Sian, Hijau, Amber, Oranye, Merah, dan Pink.
- Tombol **Pulihkan warna admin** mengembalikan aksen ke nilai dari panel admin.

Preferensi disimpan di perangkat lewat `shared_preferences`
(`myparwis_theme_mode`, `myparwis_accent_override`), sehingga tidak mengubah
pengaturan perusahaan dan tetap berlaku setelah aplikasi dibuka ulang. Warna
aksen dari admin (`accent_color`) tetap menjadi default selama pengguna belum
memilih override.

### Status Build
- ✅ `flutter analyze` - 0 errors, info-only issues
- ✅ `flutter test` - All tests pass
- ✅ `flutter build web` - Success
- ✅ `flutter build apk --debug` - Success

### Akun Demo
- `admin@myparwis.test` / `password` - Admin panel
- `rian@myparwis.test` / `password` - Customer app

### Pembayaran Midtrans (Sandbox)

Backend mendukung **Midtrans Snap sandbox** sungguhan di samping transfer
manual. Halaman Snap dibuka di **WebView dalam aplikasi** (Android/iOS); di web
dan desktop tautan dibuka di browser.

1. Daftar/masuk ke [Midtrans Sandbox](https://dashboard.sandbox.midtrans.com/)
   lalu ambil **Server Key** dan **Client Key** dari menu *Settings → Access
   Keys*.
2. Isi kredensial sandbox di `backend/.env` (jangan di-commit):
   ```dotenv
   MIDTRANS_SERVER_KEY=SB-Mid-server-xxxxxxxx
   MIDTRANS_CLIENT_KEY=SB-Mid-client-xxxxxxxx
   MIDTRANS_IS_PRODUCTION=false
   ```
3. Di dashboard Midtrans sandbox, set **Payment Notification URL** ke
   `https://<domain-publik>/api/payments/midtrans/notification`
   (gunakan tunnel seperti ngrok/Cloudflare Tunnel saat pengembangan lokal).
   Webhook ini jalur utama; status juga bisa disinkronkan manual tanpa tunnel.
4. Jalankan ulang backend (`bash backend/dev.sh`) setelah mengubah `.env`.

Alur transaksi nyata:

1. Pengguna memilih **Bayar Online • Midtrans Sandbox** pada detail pesanan.
2. Backend FastAPI membuat transaksi Snap (`POST /bookings/{code}/payments/snap`)
   dan mengembalikan `snap_redirect_url`.
3. Aplikasi membuka halaman Snap di WebView. Setelah pembayaran selesai,
   Midtrans mengarahkan ke `/payment/finish`; aplikasi mencegah halaman itu
   dimuat lalu memanggil
   `POST /api/bookings/{code}/payments/{payment_id}/sync`.
4. Endpoint sync memanggil `GET /v2/{order_id}/status` milik Midtrans dan
   menandai pembayaran lunas (`settlement` / `capture` + `fraud_status=accept`),
   sehingga status tetap benar meskipun webhook tidak sampai ke server lokal.
   Endpoint yang sama juga tersedia di Laravel (`PaymentController@sync`).

**Kredensial uji sandbox** (tidak memotong dana nyata):

| Metode | Detail |
| --- | --- |
| Kartu kredit | `4811 1111 1111 1114`, masa berlaku bebas, CVV `123`, OTP 3DS `112233` |
| Kartu gagal | `4911 1111 1111 1113` untuk menguji transaksi ditolak |
| BCA Virtual Account | Salin nomor VA dari halaman Snap, lalu konfirmasi lewat simulator Midtrans |
| QRIS / GoPay | Scan QR di simulator, atau gunakan tombol *Simulate Payment* di dashboard sandbox |

Simulator status pembayaran juga bisa dipicu dari
[dashboard sandbox](https://simulator.sandbox.midtrans.com/) untuk memicu
webhook `settlement`, `expire`, `deny`, dan lainnya.

Bila `MIDTRANS_SERVER_KEY` masih kosong, aplikasi otomatis memakai **mode
simulasi**: tombol “Bayar Online • Midtrans Sandbox” membuka halaman tiruan
Snap yang berjalan penuh, lengkap dengan:

- ringkasan pesanan, Order ID, dan hitung mundur masa berlaku;
- pilihan metode **QRIS**, **BCA Virtual Account**, dan **GoPay**;
- QR dekoratif untuk QRIS/GoPay serta nomor VA yang bisa disalin;
- tombol “Simulasikan Pembayaran” yang benar-benar memanggil
  `POST /api/bookings/{code}/payments/{payment}/simulate` dengan metode yang
  dipilih, sehingga status pembayaran dan pesanan berubah seperti transaksi
  sungguhan.

Detail di halaman simulasi (nominal, VA, payload QR, masa berlaku) dikirim
backend lewat `data.simulation`, jadi tampilannya konsisten setiap kali dibuka.
Transfer manual tetap tersedia sebagai fallback; bukti transfer yang menunggu
verifikasi admin akan menggantikan transaksi online yang belum dibayar.

### Batas Unggah Foto

`backend/dev.sh` menjalankan server PHP dengan
`upload_max_filesize=12M` dan `post_max_size=14M`. Aplikasi mengompres foto
sebelum mengunggah dan menolak berkas di atas 8 MB, sehingga foto HP 3–8 MB
tetap berhasil. Jika backend dijalankan dengan `php artisan serve` manual, set
opsi yang sama atau gunakan `bash backend/dev.sh`.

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

Arsitektur saat ini menjalankan dua layanan backend di atas **satu database
MySQL yang sama**:

| Layanan | Port | Isi |
| --- | --- | --- |
| FastAPI | `8000` | REST API (`/api`), GraphQL (`/graphql`), dokumentasi (`/docs`), file (`/storage`) |
| Laravel + Filament V3 | `8001` | Panel admin (`/admin`) dan API Laravel cadangan (`/api`) |

```bash
# Terminal 1 — Laravel + Filament V3 (sekaligus menyalakan MySQL portable)
cd backend && PORT=8001 bash dev.sh

# Terminal 2 — FastAPI (REST + GraphQL)
cd .. && bash api/run.sh

# Terminal 3 — aplikasi
flutter pub get
flutter run -d chrome
```

- Panel admin: <http://127.0.0.1:8001/admin> (`admin@myparwis.test` / `password`).
- GraphQL Playground: <http://127.0.0.1:8000/graphql>.
- Dokumentasi REST: <http://127.0.0.1:8000/docs>.

Untuk emulator Android gunakan `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api`.

### GraphQL

Endpoint tersedia di `/graphql` (alias `/api/graphql`) memakai Strawberry GraphQL.
Token Sanctum yang sama dipakai untuk REST maupun GraphQL:

```bash
curl -X POST http://127.0.0.1:8000/graphql \
  -H 'Content-Type: application/json' \
  -H 'Authorization: Bearer <token>' \
  -d '{"query":"{ settings { companyName accentColor } buses { name priceLabel } }"}'
```

Query yang tersedia antara lain `settings`, `buses`, `destinations`, `me`,
`bookings`, `booking(code)`, `bookingAvailability`, serta query admin
`adminDashboard`, `adminBookings`, `adminPayments`, `adminBuses`, dan
`adminSettings`. Mutation mencakup login/register, booking, pembayaran Midtrans,
simulasi, dan seluruh aksi admin.

Untuk HP fisik:

```bash
# USB: teruskan port backend ke HP, lalu pasang APK debug
adb reverse tcp:8000 tcp:8000
adb install -r build/app/outputs/flutter-apk/app-debug.apk

# atau jalankan langsung dari source
./run_phone.sh
```

Bila memakai Wi-Fi, pastikan HP dan komputer satu jaringan dan port `8000`
diizinkan di firewall (di Windows, profile jaringan harus **Private**, bukan
Public). Alamat server juga bisa diubah dari halaman login → **Ubah server**.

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
