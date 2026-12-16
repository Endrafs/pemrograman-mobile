# MyParwis — Aplikasi Flutter

Aplikasi pelanggan MyParwis untuk pemesanan **PO Bus** pariwisata (Big Bus & Medium Bus). Dokumentasi cara menjalankan backend, akun pengembangan, tema, dan tangkapan layar ada di README ini serta folder [`docs/`](docs/).

## Ringkasan

- Flutter 3.50.2 / Dart 3.14.
- Tema **Terang / Gelap / Ikuti sistem** dengan 8 preset warna aksen; preferensi disimpan per perangkat.
- Splash, login, registrasi, beranda, katalog PO Bus, detail PO Bus, profil.
- Booking: form tanggal/tujuan, cek ketersediaan, buat pesanan, detail + instruksi transfer.
- Pembayaran: **Midtrans Snap (sandbox)** dengan fallback transfer manual, unggah bukti DP/pelunasan, riwayat pembayaran, timeline status, pembatalan.
- **Cetak invoice** PDF setelah pembayaran **DP** dan **Pelunasan** disetujui: pratinjau, cetak, dan bagikan langsung dari aplikasi.
- **Autentikasi JWT** (Argon2 + `flutter_secure_storage`) dengan data pesanan terpisah per pengguna.
- Bukti transfer dari kamera/galeri dikompres di aplikasi (maks. 1600 px) dan diterima backend hingga 8 MB.
- **FastAPI** (REST + GraphQL) sebagai API utama di `api/`, memakai database yang sama dengan Laravel. Skema database dikelola **Alembic**.
- **Laravel + Filament V3** sebagai panel admin di `backend/`.

## Daftar PO Bus (Big Bus & Medium Bus)

Katalog “Armada” kini berupa daftar **PO Bus** dengan dua kategori resmi:

| Kategori | Pilihan jumlah seat |
| --- | --- |
| Big Bus | 50 atau 59 kursi |
| Medium Bus | 30 kursi |

Setiap PO Bus menyimpan satu penawaran dengan field:

- nama PO Bus, deskripsi, fasilitas, alamat, dan harga sewa per hari;
- jumlah seat dan **jumlah unit**;
- galeri foto (satu foto utama) serta video (URL eksternal dan/atau unggahan MP4/WebM);
- kontak reservasi: WhatsApp, Instagram, Gmail/email, Facebook, dan link resmi;
- ketentuan sewa dan ketentuan pembayaran.

**Jumlah unit membatasi booking.** Pesanan yang tumpang tindih tanggal (status
pending, menunggu verifikasi, dikonfirmasi, atau on trip) dihitung sebagai unit
terpakai. Booking baru hanya diterima selama `booked_units < unit_count`;
endpoint ketersediaan mengembalikan `unit_count`, `booked_units`,
`available_units`, dan `available`.

Video unggahan (MP4/WebM, maks. 50 MB) diputar di dalam aplikasi memakai
`video_player`: otomatis, tanpa suara, dan looping sebagai hero di atas nama PO
Bus (foto utama menjadi fallback). Halaman detail selalu mengambil data terbaru
saat dibuka, jadi video yang baru diunggah dari panel admin langsung terlihat
tanpa menutup aplikasi. Tautan Google Drive atau URL `.mp4`/`.webm` langsung
diunduh otomatis oleh server ke `bus-videos/` supaya bisa diputar sebagai loop
tanpa tombol play; tautan halaman lain seperti YouTube tetap dibuka di browser.
Foto dan logo dibatasi 8 MB per berkas.

### Mengelola PO Bus

- **Filament** (<http://MyParwis/admin> → **PO Bus**): form berisi logo PO Bus,
  informasi PO Bus, deskripsi & fasilitas, alamat, kontak reservasi, media
  video, galeri foto, serta ketentuan & pembayaran. Pilihan seat menyesuaikan
  kategori dan divalidasi di backend. Logo tampil di kartu katalog dan di
  samping kiri nama PO Bus pada halaman detail.
- **Flutter admin** (tab **PO Bus**): form yang sama, filter status/kategori,
  pemilihan logo, galeri beberapa foto, unggah/hapus video, dan hapus PO Bus.
  PO Bus yang punya riwayat pesanan tidak dapat dihapus; ubah statusnya menjadi
  nonaktif.
- **API**: `GET /api/buses`, `GET /api/buses/{id}`,
  `GET /api/buses/{id}/availability`; endpoint admin di `/api/admin/buses`
  beserta `/photos`, `/video`, dan `/logo`.

> Panel Filament, FastAPI, dan Flutter admin memakai **satu MySQL portable**
> (`127.0.0.1:3307`) serta folder media yang sama. Jadi video/logo yang
> diunggah dari panel langsung tersedia di aplikasi; tidak perlu menyalin data.

### Migrasi & seeding data PO Bus

`db-init` (Docker) menambahkan kolom PO Bus secara idempoten tanpa menghapus
data. Bila tabel sudah dibuat FastAPI tetapi belum tercatat di tabel
`migrations` Laravel, lakukan **baseline** (catat migrasi lama sebagai sudah
jalan; jangan `migrate:fresh`), lalu jalankan sisa migrasi:

```bash
cd backend
php artisan migrate:status
php artisan migrate --force
php artisan db:seed --class=BusSeeder --force
```

`BusSeeder` berisi enam PO Bus contoh: PHD Trans, MSM AFA Wisata, Qonita
Wisata, Nagita Transport, Sinar Jaya Wisata, dan Barokah Trans. Data seed lama
(Rangers, Amethyst, Angelina, Angelonia) dihapus bila belum punya pesanan; bila
sudah punya riwayat, hanya dinonaktifkan agar relasi booking tetap utuh.

## Stage 3: UI/UX Improvements (Selesai)

### Fitur Admin Panel
- **AdminLoginPage** - Login screen dengan glassmorphism
- **AdminDashboardPage** - Dasbor bergaya Figma dengan header kustom, kartu statistik 2×2, menu cepat, status operasional PO Bus, dan animasi bertahap
- **AdminBookingsPage** - Daftar pesanan dengan filter status
- **AdminPaymentsPage** - Daftar pembayaran menunggu verifikasi
- **AdminBusesPage** - Manajemen PO Bus dengan form lengkap (logo, kontak reservasi, alamat, video, ketentuan) dan unggah beberapa foto PO Bus (foto pertama otomatis menjadi foto utama)
- **AdminSettingsPage** - Pengaturan aplikasi

### Perbaikan UI/UX
- **Glassmorphism containers** dengan LiquidGlassClipper di seluruh aplikasi
- **FloatingNavBar** dengan bottom navigation untuk admin
- **Role-based routing** - Admin ke dashboard, customer ke main shell
- **Mode Terang & Gelap** (default gelap/AMOLED) plus opsi **Ikuti sistem**
- **Plus Jakarta Sans** font family
- **Aksen warna** default dari admin panel (`#7C3AED`), bisa diganti per perangkat
- **Nomor plat** tetap disimpan untuk kebutuhan internal, tetapi tidak ditampilkan di UI pelanggan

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
- ✅ `flutter analyze` - 0 error / 0 warning (hanya info deprecation lama)
- ✅ `flutter test` - **36 test lulus**
- ✅ `flutter build web` - Success
- ✅ `flutter build apk --release` - Success (`app-release.apk`, ±22,5 MB, arm64-v8a)
- ✅ FastAPI `pytest` - **26 test lulus**
- ✅ Laravel `php artisan test` - **45 test lulus / 243 assertion**

> Build APK release memakai **JDK 21** dan obfuscation:
> `JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64 flutter build apk --release --target-platform android-arm64 --obfuscate --split-debug-info=build/symbols`.
> JDK 17 memicu bug lint AGP pada plugin `image_picker_android`.
>
> APK release sengaja hanya memuat **arm64-v8a** agar ukurannya turun dari
> ±98 MB (fat APK tiga ABI) menjadi ±22 MB. Build debug tetap multi-ABI untuk
> emulator dan perangkat lama. Untuk app bundle, seluruh ABI tetap disertakan
> dan Google Play yang memilih split sesuai perangkat.
>
> **Ringan tanpa mengubah UI:** library native FVP/FFmpeg (±14 MB) hanya
> dipakai di Linux desktop dan dikeluarkan dari APK Android lewat
> `packaging.jniLibs.excludes`; Android memakai `video_player` resmi. R8
> (`minifyEnabled`) dan resource shrinker juga aktif, dan build release
> memakai `--obfuscate`. Symbol map untuk membaca stack trace crash tersimpan
> di `build/symbols/app.android-arm64.symbols` (jangan dihapus saat merilis).
> Gambar jaringan didecode sesuai ukuran tampil, semua panel berbagi satu
> `LiquidGlassLayer`, kunang-kunang berjalan ±10 fps di dalam
> `RepaintBoundary`, dan preferensi tema disimpan dengan string tetap agar
> tetap terbaca setelah update build ter-obfuscate.

### Akun Pengembangan
Akun ini dibuat oleh seeder backend untuk pengujian. Aplikasi **tidak**
menampilkan pintasan akun demo; masuklah secara manual atau lewat Google.
- `admin@myparwis.test` / `password` - panel admin web/Filament
- `rian@myparwis.test` / `password` - contoh data customer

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
   Baik API dijalankan langsung maupun lewat **Docker Compose**, key dibaca
   dari `backend/.env` (container memakai `env_file`). Tidak perlu menyalin key
   ke `.env` root Compose.
3. Di dashboard Midtrans sandbox, set **Payment Notification URL** ke
   `https://<domain-publik>/api/payments/midtrans/notification`
   (gunakan tunnel seperti ngrok/Cloudflare Tunnel saat pengembangan lokal).
   Webhook ini jalur utama; status juga bisa disinkronkan manual tanpa tunnel.
4. Jalankan ulang API setelah mengubah `.env`: `bash backend/dev.sh` (langsung)
   atau `docker compose up -d` (Docker). Cek **Profil → Status server** di
   aplikasi: kartu **Midtrans** harus menampilkan *Aktif* (bukan *Simulasi*).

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

### Batas Unggah Foto, Logo & Video

`backend/dev.sh` menjalankan server PHP dengan
`upload_max_filesize=52M` dan `post_max_size=56M` agar foto/logo (maks. 8 MB)
dan video PO Bus MP4/WebM (maks. 50 MB) dapat diunggah. Aplikasi mengompres foto
sebelum mengunggah, sehingga foto HP 3–8 MB tetap berhasil. Jika backend
dijalankan dengan `php artisan serve` manual, set opsi yang sama atau gunakan
`bash backend/dev.sh`. Jalankan ulang `bash backend/dev.sh` setelah mengubah
batas upload agar server PHP memakai konfigurasi baru.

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
> Panel admin (dasbor, PO Bus, pesanan, pembayaran, pengaturan): [`docs/admin-panel.md`](docs/admin-panel.md)

## Menjalankan

Arsitektur saat ini menjalankan dua layanan backend di atas **satu database
MySQL yang sama**:

| Layanan | Port | Isi |
| --- | --- | --- |
| FastAPI | `8000` | REST API (`/api`), GraphQL (`/graphql`), dokumentasi (`/docs`), file (`/storage`) |
| Laravel + Filament V3 | `80` | Panel admin (`http://MyParwis/admin`) dan API Laravel cadangan (`/api`) |

```bash
# Terminal 1 — Laravel + Filament V3 di http://MyParwis/admin
# (menambahkan alias host sekali dan menyalakan MySQL portable)
cd backend && bash admin.sh

# Terminal 2 — FastAPI (REST + GraphQL)
cd .. && bash api/run.sh

# Terminal 3 — aplikasi
flutter pub get
flutter run -d chrome
```

- Panel admin: <http://MyParwis/admin> (`admin@myparwis.test` / `password`).
- GraphiQL (GraphQL IDE): <http://127.0.0.1:8000/graphql>.
- Dokumentasi REST: <http://127.0.0.1:8000/docs> (Swagger UI) dan
  <http://127.0.0.1:8000/redoc> (ReDoc).

Untuk emulator Android gunakan `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api`.

**Autentikasi JWT.** Isi `JWT_SECRET` di `backend/.env` (atau `api/.env`) sebelum
dipakai di perangkat nyata; nilai contoh ada di `api/.env.example`. Login
aplikasi memakai `POST /api/auth/login`, sedangkan token dan profil per
pengguna diambil lewat `GET /api/users/me`.

> Gunakan alamat **FastAPI** `http://<host>:8000/api` agar mendapat token JWT.
> Alamat Laravel (port `80`, mis. `http://MyParwis/api`) hanya untuk panel admin;
> aplikasi tetap bisa login ke sana lewat alias `/api/auth/*`, tetapi tokennya
> Sanctum, bukan JWT. Pesan **"The route api/auth/login could not be found"**
> berarti aplikasi masih menunjuk ke Laravel lama — ubah server ke port `8000`
> atau perbarui backend Laravel.

### Login dengan Google

Tombol **Masuk dengan Google** memakai `google_sign_in` di Flutter, lalu
mengirim ID token ke `POST /api/auth/google` (FastAPI). Server memverifikasi
token ke `https://oauth2.googleapis.com/tokeninfo`, mencocokkan `aud` dengan
daftar client ID, lalu membuat/menautkan akun berdasarkan `google_id`/email.
Foto profil Google disimpan di `users.avatar_path` dan ditampilkan lewat
`avatar_url`. Pengguna juga dapat mengganti atau menghapus fotonya dari halaman
**Profil** (kamera/galeri) melalui `POST`/`DELETE /api/users/me/avatar`; foto
Google tetap dipakai sebagai awal sampai pengguna mengunggah foto sendiri.

1. Buat **OAuth Client ID** di Google Cloud Console:
   - **Web application** — dipakai sebagai `serverClientId` Android dan
     menjadi `aud` yang diterima server.
   - **Android** — daftarkan package `com.example.prototype` beserta SHA-1
     fingerprint keystore debug/release.
   - **iOS** — bila memakai iPhone/macOS.
   Aktifkan **Google Identity Services** pada project tersebut.
2. Isi daftar client ID yang diizinkan di `api/.env` (atau `backend/.env`),
   dipisah koma:
   ```dotenv
   GOOGLE_CLIENT_IDS=123-web.apps.googleusercontent.com,456-ios.apps.googleusercontent.com
   ```
3. Build Flutter dengan client ID yang sesuai:
   ```bash
   # Android: Web/server client ID dipakai sebagai serverClientId
   flutter run \
     --dart-define=GOOGLE_SERVER_CLIENT_ID=123-web.apps.googleusercontent.com
   # iOS/macOS juga membutuhkan client ID aplikasi
   flutter run \
     --dart-define=GOOGLE_CLIENT_ID=456-ios.apps.googleusercontent.com
   ```
4. iOS: tambahkan `GIDClientID` (client ID iOS) di `ios/Runner/Info.plist`.
   Android: bila tidak memakai `google-services.json`, `serverClientId` di atas
   sudah cukup. Untuk build release, daftarkan juga SHA-1 keystore release.

Bila `GOOGLE_CLIENT_IDS` atau dart-define belum diisi, tombol tetap tampil
tetapi menampilkan pesan bahwa login Google belum dikonfigurasi, bukan gagal
tanpa penjelasan.

**Migrasi database.** `bash api/run.sh` otomatis menjalankan Alembic. Untuk
menjalankannya manual:

```bash
cd api && python3 -m app.migrate
```

Database lama yang dibuat sebelum Alembic akan ditandai sebagai revisi `0001`
lalu dinaikkan ke `head` tanpa membuat ulang tabel.

**Linux desktop:** `video_player` resmi tidak mendukung Linux, jadi aplikasi
memakai plugin `fvp` (libmdk + FFmpeg bawaan) khusus di platform Linux. Build
pertama akan mengunduh SDK video (±20 MB) dan memakai dekoder FFmpeg software
agar tidak crash di driver GPU WSL 2. Jalankan dengan `flutter run -d linux`;
platform Android/iOS/web tetap memakai implementasi resmi.

**Tampilan liquid glass:** halaman utama memakai `liquid_glass_renderer` untuk
search bar, hero, kartu tujuan, dan bottom bar. Semua warna
diambil dari `Theme.of(context).colorScheme`, jadi Light/Dark dan warna aksen
mengikuti pengaturan pengguna. Kaca dibuat bening agar terbaca sebagai kaca:
tint/opacity rendah, `frost` 0–0,9, dan satu `LiquidGlassLayer` bersama di
`AuroraBackground` untuk semua panel halaman. Setiap layer memakai **depth**
(ketebalan bevel / `refractionHeight`) dan **splay** (sebaran refraksi /
`refractionAmount`) yang konsisten, sehingga tepi kaca punya ketebalan 3D dan
pantulan yang menyebar tanpa membuat latar buram. Efek fluida muncul dari
indikator bottom bar yang melebur ke bar (`LiquidGlassBlendGroup`) sambil
memanjang-menyempit saat bergerak, glow sentuh pada hero, dan squash-stretch
(`LiquidStretch`) pada search bar, avatar, serta tombol kembali. Hanya hero dan
bottom bar yang butuh sampel sendiri, dan keduanya dibungkus
`LiquidGlassCapture` kecil sehingga pembacaan backdrop hanya seluas panel, bukan
seluruh layar. Kartu PO Bus memakai scrim translusen biasa (bukan kaca) agar
carousel tidak menyalin backdrop per kartu. Dengan begitu kaca tetap mengikuti
konten saat daftar di-scroll tanpa salinan backdrop besar tiap panel. Latar
halaman utama memakai orb ambient dan kunang-kunang tema yang ringan (sekitar
10 fps, 8 partikel, tanpa `MaskFilter.blur`, otomatis berhenti saat tab
tersembunyi atau mode kurangi animasi aktif). Perpindahan tab memakai `PageView`
sehingga bisa digeser atau diketuk dengan animasi, dan route baru memakai
transisi halaman global `FadeForwards`/`Cupertino`.
Refraksi penuh membutuhkan Impeller + Flutter GPU; flag `EnableFlutterGPU`
sudah diaktifkan untuk Android dan iOS/macOS. Di web, Linux, atau perangkat
yang tidak mendukung Flutter GPU, renderer otomatis beralih ke `FakeGlass`.
Gambar PO Bus juga didekode sesuai ukuran tampil (`memCacheWidth`) dan daftar
horizontal memakai cache ekstent kecil supaya memori/GPU lebih hemat.

### Akses panel admin di http://MyParwis/admin

`backend/admin.sh` menambahkan alias host `127.0.0.1 MyParwis` ke `/etc/hosts`
sekali, lalu menyalakan Laravel di port `80` sehingga panel Filament dapat
dibuka lewat <http://MyParwis/admin>. Port 80 memerlukan `sudo`; MySQL tetap
berjalan sebagai pengguna biasa. Bila port 80 sudah dipakai aplikasi lain atau
Anda tidak ingin memakai sudo, jalankan mode biasa:

```bash
cd backend && PORT=8001 bash dev.sh
# panel admin: http://127.0.0.1:8001/admin
```

**Windows:** tambahkan baris berikut ke
`C:\Windows\System32\drivers\etc\hosts` (buka Notepad sebagai Administrator),
lalu akses <http://MyParwis/admin> dari browser Windows:

```text
127.0.0.1 MyParwis
```

### Menjalankan dengan Docker Compose

Cara paling praktis: **FastAPI + Adminer** dijalankan sebagai container,
sementara database memakai **MySQL portable di host** (`127.0.0.1:3307`) yang
sama dengan Laravel/Filament. Dengan begitu, PO Bus yang diubah lewat
`http://MyParwis/admin` langsung terlihat oleh aplikasi. Aplikasi Flutter tetap
berjalan di luar container. Konfigurasi ada di
[`docker-compose.yml`](docker-compose.yml).

**Prasyarat (Windows/WSL):** Docker Desktop sudah terpasang dan integrasi WSL 2
diaktifkan (Docker Desktop → *Settings* → *Resources* → *WSL Integration* →
aktifkan distro yang dipakai). Pastikan `docker version` berhasil di terminal.

```bash
# 1. Cara paling praktis: satu perintah untuk memeriksa Docker, menyalakan
#    MySQL portable, membangun container, dan menunggu API sehat.
bash docker-up.sh

# 2. Lihat status dan log
docker compose ps
docker compose logs -f api

# 3. Matikan container (data ada di MySQL portable, tetap aman)
docker compose down
```

Jika ingin manual:

```bash
bash backend/.mysql/start.sh     # database bersama Laravel/Filament
cp .env.example .env            # sesuaikan kredensial bila perlu
docker compose up -d --build
```

> **Penting:** jangan menjalankan API host (`bash api/run.sh`) bersamaan dengan
> container `api`; keduanya memakai port `8000`. `docker-up.sh` dan
> `api/run.sh` sekarang sama-sama memeriksa bentrok port dan memberi pesan yang
> jelas. Container `db-init` memang berhenti dengan kode `0` setelah skema
> siap — itu normal, bukan kerusakan.

| Layanan | Port host | Keterangan |
| --- | --- | --- |
| MySQL portable (host) | `3307` | Database `myparwis`, dipakai bersama Laravel/Filament |
| `db-init` | – | Sekali jalan: membuat tabel yang belum ada sebelum API menyala |
| `api` | `8000` | FastAPI (`/api`, `/graphql`, `/docs`, `/health`) |
| `adminer` | `8081` | Kelola database lewat browser |

- Cek API: <http://127.0.0.1:8000/health> → `{"status":"ok","database":"connected","mysql_version":"8.4.x",...}`.
- Adminer: <http://127.0.0.1:8081> → *System* **MySQL**, *Server*
  **host.docker.internal**, *Username/Password/Database* sesuai isi `.env`.
- Ingin database di dalam container? Nyalakan profil khusus
  `docker compose --profile docker-db up -d mysql` lalu set `DATABASE_URL`
  container API ke `mysql:3306`. Jangan jalankan bersamaan dengan MySQL
  portable karena keduanya memakai port `3307`.
- `db-init` menyiapkan **skema** dan menambahkan kolom PO Bus secara idempoten
  tanpa menghapus data. Data contoh PO Bus ditambahkan lewat
  `php artisan db:seed --class=BusSeeder --force` (lihat bagian *Daftar PO Bus*).
- Kredensial **Midtrans** dibaca otomatis dari `backend/.env` lewat `env_file`;
  jangan menyalinnya ke `.env` root Compose. Setelah mengubah key, jalankan
  `docker compose up -d` agar container API dibuat ulang.
- Kode di `api/app` di-mount ke container, jadi perubahan langsung terlihat
  berkat `uvicorn --reload`.

Di aplikasi, arahkan server ke `http://127.0.0.1:8000/api` (USB + `adb reverse`)
atau `http://<IP-komputer>:8000/api` (Wi-Fi). Alamat bisa diubah dari
**Profil → Status server → Ubah alamat server** atau dari halaman login.

### Status server di aplikasi

Menu **Profil → Status server** menampilkan kondisi backend secara terpisah:

- **API MyParwis** — *Online* bila server merespons, lengkap dengan kode HTTP
  dan latensi.
- **Database MySQL** — *Terhubung* bila `GET /health` membalas `200` dengan
  `database: "connected"`, serta menampilkan versi MySQL.
- **Midtrans** — *Aktif* bila `MIDTRANS_SERVER_KEY` terisi (mode *Sandbox*),
  *Simulasi* bila masih kosong. Status ini hanya menampilkan mode/presence key,
  bukan isi key.
- Bila database mati, API membalas **HTTP 503** (`database: "error"`), sehingga
  status API tetap *Online* tetapi database *Tidak terhubung*.
- Alamat server dapat diubah langsung dari halaman ini dan disimpan di
  `shared_preferences`. Tombol **Muat ulang** / tarik ke bawah untuk memeriksa
  ulang.

### GraphQL

Endpoint tersedia di `/graphql` (alias `/api/graphql`) memakai Strawberry GraphQL.
Buka salah satu URL itu di browser untuk **GraphiQL** interaktif; skema GraphQL
juga bisa diintrospeksi lewat `__schema` seperti biasa. Access token JWT yang
sama dipakai untuk REST maupun GraphQL. Aplikasi Flutter saat ini memakai REST
di `/api`, sementara GraphQL tersedia untuk klien lain atau pengembangan
lanjutan.

Dokumentasi REST interaktif ada di `/docs` (Swagger UI) dan `/redoc`
(ReDoc), dengan skema OpenAPI di `/openapi.json`. Alias `/api/docs`,
`/api/redoc`, dan `/api/openapi.json` juga tersedia agar konsisten dengan
prefix API yang dipakai aplikasi.

Contoh query GraphQL:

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
