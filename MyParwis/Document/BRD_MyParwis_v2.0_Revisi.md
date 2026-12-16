# Catatan Revisi Dokumen

Dokumen ini merupakan **revisi sinkronisasi** dari *Business Requirement Document (BRD) MyParwis versi 1.0*. Seluruh pernyataan mengenai arsitektur, ruang lingkup, teknologi, model data, alur bisnis, dan kriteria penerimaan telah disesuaikan dengan implementasi proyek yang berjalan saat ini.

| Item | Keterangan |
| --- | --- |
| Versi dokumen | **2.0 — Revisi Sinkronisasi Implementasi** |
| Tanggal revisi | 16 Desember 2026 |
| Status | Final revisi untuk peninjauan akademik |
| Sumber sinkronisasi | Kode `lib/`, `api/`, `backend/`, `README.md`, dan `docs/` pada repositori MyParwis |
| Platform utama | Android (Flutter), dengan dukungan web dan Linux desktop |

## Ringkasan Perubahan dari Versi 1.0

| Aspek | BRD v1.0 (rencana awal) | Implementasi saat ini (v2.0) | Alasan perubahan |
| --- | --- | --- | --- |
| Backend utama | Laravel headless sebagai satu-satunya API | **FastAPI** sebagai API utama (REST + GraphQL), **Laravel + Filament** sebagai panel admin web dan API cadangan | Memisahkan API aplikasi dari panel operasional, mempercepat pengembangan REST/GraphQL, dan tetap mempertahankan Filament untuk admin |
| Autentikasi | Token Sanctum | **JWT (HS256) + Argon2id**, tetap menerima token Sanctum lama, plus **Google Sign-In** | Keamanan token modern, kompatibilitas data lama, dan kenyamanan pengguna |
| Panel admin | Tidak ada dashboard web; semua di dalam aplikasi | **Dua panel**: panel admin Flutter in-app dan panel web Filament V3 | Operasional ringan dari HP dan pekerjaan intensif dari browser |
| Pembayaran | Transfer manual saja | **Transfer manual + Midtrans Snap sandbox**, termasuk webhook, sinkronisasi status, dan mode simulasi | Mendukung pembayaran daring tanpa menghilangkan fallback manual |
| Inventaris | Satu unit bus per data | **PO Bus** dengan kategori Big Bus/Medium Bus, `unit_count`, banyak foto, logo, video, kontak, dan ketentuan | Model bisnis penyewaan PO Bus yang sebenarnya |
| Perhitungan biaya | Tarif per hari | Tarif per hari × durasi + biaya tujuan, **DP persentase**, sisa pelunasan, invoice PDF | Kebutuhan transaksi dan pertanggungjawaban finansial |
| Status pesanan | Pending, Confirmed, Completed, Cancelled | **Pending → Menunggu Verifikasi → Dikonfirmasi → Berjalan → Selesai**, plus Dibatalkan, dengan riwayat status | State machine operasional yang lebih lengkap |
| Tema | Pure Black AMOLED dengan aksen merah | **Terang/Gelap/Ikuti sistem** dengan 8 preset aksen; default gelap dan aksen dari admin (`#7C3AED`) | Fleksibilitas aksesibilitas dan identitas visual |
| Arsitektur Flutter | Model-View-Presenter (MVP) ketat | **Feature-first + Provider/ChangeNotifier + service layer** | Lebih ringkas untuk ukuran proyek, tetap menjaga separation of concerns |
| Platform | Android saja | **Android utama**, proyek juga berjalan di web dan Linux desktop; struktur iOS tersedia | Fleksibilitas demonstrasi dan pengujian |
| Deployment | Localhost/VPS sederhana | **Docker Compose**, MySQL portable bersama, Adminer, dan skrip pengembangan | Reproduksibilitas lingkungan dan kemudahan demonstrasi |
| Pengujian | Rencana pengujian manual | **36 test Flutter, 26 test FastAPI, 45 test Laravel (243 assertion)** | Verifikasi otomatis untuk alur inti |

> **Cara membaca dokumen:** Bagian yang menyebut “saat ini” merujuk pada implementasi per 16 Desember 2026. Rencana pengembangan lanjutan tetap dicantumkan pada Lampiran C agar dokumen tidak kehilangan fungsi sebagai dokumen kebutuhan bisnis.

# 1. Ringkasan Eksekutif

*Business Requirement Document* (BRD) ini merumuskan kebutuhan bisnis, ruang lingkup, arsitektur tingkat tinggi, model data, alur proses, dan kriteria penerimaan sistem **MyParwis**. MyParwis adalah platform digital untuk **penyewaan PO Bus pariwisata** yang menghubungkan pelanggan dengan pengelola armada melalui aplikasi mobile, panel admin, dan API terpusat.

Sistem saat ini mengusung pendekatan **mobile-first dengan backend terpusat**. Aplikasi pelanggan dibangun dengan **Flutter 3.50.2 / Dart 3.14** dan menjadi kanal utama untuk eksplorasi katalog PO Bus, pengecekan ketersediaan, pemesanan, pembayaran, pelacakan status, serta pencetakan invoice. Android menjadi target utama, tetapi proyek Flutter juga dapat dijalankan di web dan Linux desktop untuk kebutuhan demonstrasi dan pengujian.

Di sisi peladen, terdapat dua komponen yang saling melengkapi dan memakai **satu database MySQL 8.4.5 yang sama**:

1. **FastAPI (Python 3.12)** sebagai API utama yang menyediakan **REST** (`/api`) dan **GraphQL** (`/graphql`), autentikasi JWT, logika reservasi, pembayaran Midtrans, pengelolaan media, serta dokumentasi OpenAPI.
2. **Laravel 13.45 + Filament V3** sebagai **panel admin web** di `/admin` untuk pengelolaan PO Bus, pesanan, pembayaran, tujuan, dan pengaturan aplikasi. Laravel juga menyediakan API cadangan (`/api`) dengan Sanctum agar aplikasi tetap dapat terhubung bila diarahkan ke alamat Laravel.

Fitur bisnis yang sudah berjalan mencakup katalog **PO Bus Big Bus dan Medium Bus**, ketersediaan berbasis **jumlah unit**, reservasi dengan validasi tanggal, pembayaran **DP dan pelunasan** melalui transfer manual atau **Midtrans Snap sandbox**, verifikasi pembayaran oleh admin, riwayat dan timeline status, pembatalan sesuai aturan, **invoice PDF**, login Google, tema terang/gelap, pengaturan warna aksen, serta status server di aplikasi.

| Komponen | Teknologi / Implementasi |
| --- | --- |
| Aplikasi pelanggan | Flutter 3.50.2, Dart 3.14, Provider/ChangeNotifier, REST JSON |
| API utama | FastAPI, SQLAlchemy 2, Strawberry GraphQL, Alembic, PyJWT, Argon2id |
| Panel admin web | Laravel 13.45, Filament 3.3.61, Sanctum, Blade/Livewire |
| Database | MySQL 8.4.5, satu basis data `myparwis` di port `3307` |
| Pembayaran | Midtrans Snap sandbox + transfer manual; mode simulasi bila kunci belum diisi |
| Deployment | Docker Compose (API + Adminer), MySQL portable di host, skrip `admin.sh`/`dev.sh` |
| Pengujian | 36 test Flutter, 26 test FastAPI, 45 test Laravel / 243 assertion |

Dengan cakupan tersebut, MyParwis tidak lagi sekadar rancangan aplikasi mobile. Sistem sudah merupakan **MVP fungsional end-to-end** yang dapat mendemonstrasikan perjalanan pelanggan dari eksplorasi katalog hingga invoice, sekaligus perjalanan admin dari pengelolaan armada hingga verifikasi pembayaran dan penyelesaian perjalanan.

# 2. Latar Belakang dan Justifikasi Bisnis

## 2.1 Konteks

Industri penyewaan bus pariwisata memiliki karakteristik operasional yang berbeda dari penyewaan kendaraan biasa. Satu **PO Bus** dapat memiliki beberapa unit dengan kategori dan kapasitas berbeda, tarif harian, fasilitas, kontak reservasi, serta ketentuan pembayaran yang khas. Pelanggan biasanya perlu menghubungi agen untuk mengetahui ketersediaan unit pada rentang tanggal tertentu, menegosiasikan harga, dan mengirim bukti transfer secara manual.

Pola tersebut menimbulkan beberapa masalah struktural:

- informasi armada tersebar di brosur, media sosial, dan percakapan pribadi;
- ketersediaan unit tidak terlihat secara real-time sehingga rawan tumpang tindih;
- verifikasi pembayaran bergantung pada pengecekan manual;
- riwayat transaksi sulit diaudit;
- pelanggan tidak memiliki visibilitas status pesanan yang memadai.

MyParwis menjawab masalah tersebut dengan menyatukan katalog, ketersediaan, reservasi, pembayaran, verifikasi, dan pelaporan status ke dalam satu ekosistem digital. Pendekatan ini selaras dengan ekspektasi pelanggan modern yang menginginkan layanan **on-demand, transparan, dan dapat diselesaikan secara mandiri**.

## 2.2 Problem Statement

1. **Aksesibilitas reservasi terbatas.** Pelanggan harus menghubungi agen berulang kali untuk memastikan ketersediaan armada, harga, dan fasilitas.
2. **Risiko pemesanan ganda.** Pencatatan jadwal yang tidak terpusat membuat beberapa pelanggan dapat memesan unit yang sama pada tanggal beririsan.
3. **Visibilitas stok armada rendah.** Jumlah unit per PO Bus tidak tergambar dengan jelas, sehingga kapasitas layanan sulit dipantau.
4. **Verifikasi pembayaran lambat.** Bukti transfer manual menumpuk dan tidak memiliki status yang jelas antara belum diverifikasi, disetujui, dan ditolak.
5. **Riwayat transaksi tidak transparan.** Pelanggan sulit mengetahui status terkini, sisa tagihan, dan riwayat perubahan status pesanan.
6. **Beban operasional admin tinggi.** Admin membutuhkan satu tempat untuk mengelola armada, pesanan, pembayaran, dan pengaturan brand tanpa berpindah-pindah alat.
7. **Dokumen transaksi tidak standar.** Bukti pembayaran dan invoice tidak selalu tersedia dalam format yang mudah dicetak atau dibagikan.

## 2.3 Solusi yang Diusulkan

MyParwis mengimplementasikan solusi berikut:

1. **Aplikasi pelanggan terpadu.** Satu aplikasi Flutter untuk eksplorasi katalog, reservasi, pembayaran, riwayat, invoice, profil, dan pengaturan tampilan.
2. **Katalog PO Bus digital.** Setiap PO Bus memiliki nama, logo, kategori, jumlah seat, jumlah unit, fasilitas, deskripsi, alamat, kontak reservasi, galeri foto, video, ketentuan sewa, ketentuan pembayaran, dan tarif per hari.
3. **Validasi ketersediaan berbasis unit.** Sistem menghitung pesanan yang beririsan pada status yang memblokir ketersediaan dan membandingkannya dengan `unit_count`. Booking baru hanya diterima bila masih ada unit tersedia.
4. **Alur pembayaran fleksibel.** Pelanggan dapat memilih **Midtrans Snap sandbox** atau **transfer manual** untuk DP dan pelunasan. Admin memverifikasi bukti manual; pembayaran Midtrans disinkronkan melalui webhook atau endpoint sinkronisasi.
5. **State machine pesanan dan riwayat status.** Setiap perubahan status dicatat pada `booking_status_histories`, sehingga pelanggan dan admin memiliki jejak audit yang sama.
6. **Invoice PDF di perangkat.** Invoice dibuat setelah pembayaran DP atau pelunasan disetujui, lalu dapat dipratinjau, dicetak, atau dibagikan langsung dari aplikasi.
7. **Dua kanal admin.** Panel admin Flutter untuk operasional cepat dari HP dan panel Filament untuk pekerjaan intensif dari browser. Keduanya memakai database dan media yang sama.
8. **API tunggal sebagai sumber kebenaran.** Aplikasi tidak mengakses database secara langsung. Seluruh operasi melewati REST/GraphQL dengan validasi server-side.
9. **Pengalaman visual adaptif.** Tema terang, gelap, dan ikuti sistem, dengan delapan preset aksen dan efek *liquid glass* yang tetap menghormati preferensi pengguna.

## 2.4 Justifikasi Teknis dan Bisnis

| Keputusan | Justifikasi |
| --- | --- |
| Flutter untuk klien | Satu basis kode untuk Android, web, dan Linux desktop; ekosistem widget matang; cocok untuk UI kustom dan demonstrasi lintas perangkat |
| FastAPI sebagai API utama | Produktivitas tinggi, dokumentasi OpenAPI otomatis, dukungan REST dan GraphQL, serta ekosistem Python yang kuat untuk integrasi pembayaran |
| Laravel + Filament untuk admin | Filament menyediakan resource CRUD, tabel, form, aksi, dan otorisasi dengan cepat; Laravel mempertahankan ekosistem PHP yang sudah dipakai pada tahap awal |
| MySQL | Relasional, matang, mendukung transaksi ACID, dan sudah terintegrasi dengan Laravel serta SQLAlchemy |
| JWT + Argon2id | Token stateless yang mudah dipakai REST/GraphQL, hashing password modern, dan kompatibilitas dengan akun lama |
| Google Sign-In | Mengurangi friksi registrasi dan memanfaatkan identitas yang sudah terverifikasi |
| Midtrans Snap | Gateway populer di Indonesia dengan mode sandbox, mendukung kartu, VA, QRIS, dan e-wallet; tetap ada fallback manual |
| Docker Compose | Menyatukan lingkungan API dan Adminer, mengurangi perbedaan konfigurasi antar mesin |
| Provider/ChangeNotifier | Cukup ringan untuk ukuran aplikasi, mudah diuji, dan tidak memaksakan boilerplate MVP yang berlebihan |
| Feature-first | Memudahkan pencarian kode berdasarkan domain bisnis (`auth`, `bookings`, `buses`, `admin`) dan menjaga batas modul |

## 2.5 Prinsip Desain Produk

1. **Server sebagai sumber kebenaran.** Harga, DP, sisa pembayaran, ketersediaan, dan status pesanan dihitung dan divalidasi di server.
2. **Transparansi biaya.** Pelanggan melihat rincian tarif, biaya tujuan, total, DP, dan sisa pelunasan sebelum memesan.
3. **Idempotensi dan keamanan operasi.** Aksi admin yang mengubah status divalidasi terhadap status saat ini; pembayaran yang sudah diproses tidak dapat diproses ulang.
4. **Graceful degradation.** Bila Midtrans belum dikonfigurasi, aplikasi masuk ke mode simulasi; bila database mati, API membalas `503` dengan status yang dapat dibaca aplikasi.
5. **Satu data, banyak antarmuka.** Panel Flutter, panel Filament, REST, dan GraphQL memakai database dan folder media yang sama.
6. **Aksesibilitas dan kenyamanan.** Tema tidak dipaksa gelap; pengguna dapat memilih terang, gelap, atau mengikuti sistem.

# 3. Tujuan Bisnis

1. **Mendigitalkan siklus reservasi PO Bus secara end-to-end**, dari pencarian armada hingga invoice dan penyelesaian perjalanan.
2. **Menghilangkan ketergantungan pada komunikasi manual** untuk pengecekan ketersediaan, pemesanan, dan pelacakan status.
3. **Mencegah pemesanan ganda** melalui validasi ketersediaan berbasis rentang tanggal dan jumlah unit.
4. **Menyediakan katalog armada yang transparan** dengan spesifikasi, fasilitas, foto, video, kontak, dan ketentuan yang dapat diakses kapan saja.
5. **Mempercepat proses pembayaran dan verifikasi** melalui Midtrans Snap serta alur verifikasi manual yang terstruktur.
6. **Memberikan visibilitas finansial** berupa DP, sisa pelunasan, riwayat pembayaran, dan invoice PDF.
7. **Menyatukan operasional admin** dalam dua kanal yang konsisten: aplikasi Flutter dan panel web Filament.
8. **Menyediakan API yang terdokumentasi dan dapat diuji** melalui OpenAPI, ReDoc, GraphiQL, dan pengujian otomatis.
9. **Menjaga pengalaman pengguna yang konsisten** di berbagai ukuran layar dan mode tampilan.
10. **Menghasilkan dokumentasi dan artefak akademik** yang dapat dipertanggungjawabkan, termasuk BRD, PRD, panduan instalasi, dan hasil pengujian.

# 4. Ruang Lingkup

## 4.1 Aplikasi Pelanggan (Flutter)

| Fitur | Deskripsi implementasi |
| --- | --- |
| Splash dan pemulihan sesi | Menampilkan splash, memulihkan token, mengambil pengaturan aplikasi, dan mendeteksi alamat server yang aktif |
| Registrasi dan login | Form nama, email, telepon, password, konfirmasi password; login email/password; validasi di klien dan server |
| Login Google | Mengirim ID token Google ke `POST /api/auth/google`; akun ditautkan berdasarkan `google_id` atau email |
| Beranda | Sapaan pengguna, pencarian, hero brand, tujuan populer, PO Bus pilihan, dan navigasi bawah |
| Katalog PO Bus | Daftar PO Bus aktif, pencarian nama/alamat/plat, filter kategori Big Bus/Medium Bus, pull-to-refresh, empty/error state |
| Detail PO Bus | Logo, foto utama, galeri, video hero (autoplay, mute, loop), fasilitas, deskripsi, alamat, kontak WhatsApp/Instagram/email/Facebook/link resmi, ketentuan sewa, ketentuan pembayaran, tarif |
| Form reservasi | Rentang tanggal, tujuan opsional, titik jemput, catatan, ringkasan biaya langsung, pengecekan ketersediaan |
| Detail pesanan | Status, ringkasan perjalanan, rincian biaya, instruksi pembayaran, unggah bukti, riwayat pembayaran, timeline status, pembatalan |
| Pembayaran manual | Unggah bukti DP/pelunasan dari kamera atau galeri, kompresi gambar, batas unggah server 8 MB |
| Pembayaran Midtrans | Membuka Snap di WebView (Android/iOS), browser (web/desktop), sinkronisasi status, dan mode simulasi bila kunci belum diisi |
| Invoice | Pratinjau, cetak, dan bagikan invoice PDF setelah DP atau pelunasan disetujui |
| Riwayat pesanan | Filter semua/aktif/selesai, petunjuk pembayaran menunggu verifikasi, penyegaran otomatis |
| Profil | Data akun, unggah/hapus avatar, kontak perusahaan, informasi DP, tentang aplikasi, logout |
| Tema dan warna | Terang, gelap, ikuti sistem; delapan preset aksen; tombol pulihkan warna admin |
| Status server | Status API, database, dan Midtrans; latensi; ubah alamat server; muat ulang |
| Penanganan kondisi | Loading indicator, empty state, pesan galat ramah, timeout, dan fallback koneksi |

## 4.2 Panel Admin

| Kanal | Fitur |
| --- | --- |
| Panel admin Flutter | Dasbor statistik, manajemen PO Bus (CRUD, logo, foto, video), pesanan (cari/filter/detail/aksi status), pembayaran (cari/filter/detail, setujui/tolak), pengaturan aplikasi, dan menu muat ulang/logout |
| Panel web Filament | Resource PO Bus, Tujuan, Pesanan, Pembayaran, dan Pengaturan Aplikasi; login khusus admin; aksi verifikasi dan perubahan status |
| Otorisasi | Role `admin` diperiksa di API (`get_admin_user`) dan di Filament (`canAccessPanel`); pelanggan menerima `403` |
| Konsistensi data | Kedua panel memakai database MySQL dan folder media `backend/storage/app/public` yang sama |

## 4.3 Backend dan API

| Komponen | Cakupan |
| --- | --- |
| FastAPI REST | Autentikasi, pengguna, katalog, tujuan, ketersediaan, pesanan, pembayaran, Midtrans, admin, pengaturan, health check |
| FastAPI GraphQL | Query katalog/pesanan/admin dan mutation autentikasi, booking, pembayaran, serta aksi admin |
| Laravel API cadangan | Endpoint setara untuk autentikasi Sanctum, katalog, booking, pembayaran, dan admin |
| Dokumentasi | Swagger UI (`/docs`), ReDoc (`/redoc`), OpenAPI (`/openapi.json`), GraphiQL (`/graphql`) |
| Migrasi | Alembic untuk FastAPI; migrasi Laravel untuk panel admin; `db-init` idempoten untuk Docker |
| Media | `/storage` untuk foto, logo, video, dan bukti pembayaran; impor video dari Google Drive/URL MP4/WebM |
| Integrasi eksternal | Midtrans Snap/notification/status API dan Google ID token verification |

## 4.4 Platform dan Deployment

- **Android** menjadi target utama aplikasi pelanggan dan panel admin in-app.
- Proyek Flutter juga dapat dijalankan di **web** dan **Linux desktop**; struktur proyek iOS tersedia, meskipun bukan target utama.
- **Docker Compose** menjalankan FastAPI dan Adminer; MySQL portable berjalan di host pada port `3307` agar dipakai bersama Laravel/Filament.
- Panel admin web dijalankan melalui `backend/admin.sh` (port 80) atau `PORT=8001 bash backend/dev.sh` sebagai fallback.
- API utama berjalan di port `8000`; aplikasi dapat diarahkan ke `http://127.0.0.1:8000/api`, `http://10.0.2.2:8000/api` (emulator), atau IP LAN komputer.

## 4.5 Di Luar Ruang Lingkup

Fitur berikut **tidak** menjadi bagian dari implementasi saat ini:

1. Pelacakan GPS real-time pergerakan armada di peta.
2. Chat atau layanan pelanggan interaktif di dalam aplikasi.
3. Push notification berbasis server eksternal (FCM/APNs).
4. Dukungan multi-bahasa dan konversi mata uang otomatis.
5. Ulasan, rating, atau komentar publik terhadap PO Bus.
6. Otomasi refund dan rekonsiliasi keuangan penuh.
7. Integrasi akuntansi/pajak pihak ketiga.
8. Publikasi otomatis ke Google Play Store.
9. Aplikasi iOS sebagai target rilis wajib.
10. Manajemen pengguna lanjutan (misalnya RBAC granular, audit log tingkat lanjut).

## 4.6 Matriks Status Implementasi

| Kapabilitas | Status | Catatan |
| --- | --- | --- |
| Registrasi, login, logout | Selesai | JWT + Argon2id; token lama Sanctum tetap diterima |
| Login Google | Selesai | Aktif bila `GOOGLE_CLIENT_IDS` dan client ID Flutter diisi |
| Katalog PO Bus | Selesai | Pencarian, filter kategori, detail, galeri, video, kontak |
| Ketersediaan multi-unit | Selesai | `unit_count`, status pemblokir, endpoint availability |
| Reservasi dan perhitungan biaya | Selesai | Server menghitung durasi, total, DP, sisa |
| Pembayaran manual | Selesai | DP/pelunasan, unggah bukti, verifikasi admin |
| Midtrans Snap | Selesai | Sandbox, webhook, sync, simulasi |
| Invoice PDF | Selesai | Dibuat di perangkat setelah pembayaran disetujui |
| Riwayat dan timeline status | Selesai | `booking_status_histories` |
| Pembatalan | Selesai | Aturan status dan DP disetujui |
| Panel admin Flutter | Selesai | Dasbor, PO Bus, pesanan, pembayaran, pengaturan |
| Panel admin Filament | Selesai | Resource PO Bus, tujuan, pesanan, pembayaran, pengaturan |
| Tema dan aksen | Selesai | Terang/gelap/sistem, 8 preset |
| Status server | Selesai | API, database, Midtrans |
| GraphQL | Selesai | Query dan mutation utama |
| GPS, chat, push, ulasan, multi-bahasa | Belum | Di luar ruang lingkup versi ini |

# 5. Stakeholders dan Pengguna

| Stakeholder | Peran dan Tanggung Jawab |
| --- | --- |
| **Pelanggan (Customer)** | Menggunakan aplikasi Flutter untuk mengeksplorasi katalog PO Bus, memeriksa ketersediaan, membuat pesanan, membayar DP/pelunasan, mengunggah bukti, memantau status, dan mengunduh invoice. |
| **Administrator (Admin)** | Mengelola PO Bus, tujuan, pesanan, pembayaran, dan pengaturan melalui panel Flutter atau Filament. Memverifikasi pembayaran, mengubah status perjalanan, dan menjaga akurasi inventaris. |
| **Mahasiswa / Pengembang** | Saelendra Farell Syahbana. Merancang kebutuhan, membangun aplikasi Flutter, API FastAPI, panel Laravel/Filament, skema MySQL, pengujian, dokumentasi, dan evaluasi akhir. |
| **Dosen Pengampu** | Memberikan arahan akademik, menguji fungsionalitas, dan menilai kesesuaian proyek dengan rubrik mata kuliah Pemrograman Mobile. Tidak menjadi pengguna harian aplikasi. |

**Catatan peran:** Administrator dapat bekerja dari dua kanal. Panel Flutter cocok untuk verifikasi cepat saat berada di lapangan; panel Filament cocok untuk pengelolaan data dalam jumlah besar, penyuntingan konten, dan pekerjaan berbasis browser.

# 6. Persyaratan Fungsional

## 6.1 Autentikasi dan Manajemen Akun

1. Sistem harus menyediakan registrasi akun pelanggan dengan nama, email, nomor telepon, password, dan konfirmasi password.
2. Sistem harus memvalidasi format email, panjang password minimal 8 karakter, dan kecocokan konfirmasi password.
3. Sistem harus menyediakan login email/password dan mengembalikan **access token JWT** beserta profil pengguna.
4. Sistem harus mendukung **login Google** melalui verifikasi ID token ke endpoint Google, pencocokan `aud`, pemeriksaan issuer, dan status email terverifikasi.
5. Sistem harus membedakan peran `customer` dan `admin` serta mengarahkan pengguna ke antarmuka yang sesuai.
6. Sistem harus menyimpan token di penyimpanan aman perangkat (`flutter_secure_storage`) dan memulihkan sesi saat aplikasi dibuka kembali.
7. Sistem harus menyediakan logout yang menghapus token perangkat dan, bila memakai token Sanctum, mencabut token di server.
8. Pengguna harus dapat mengganti atau menghapus foto profil melalui kamera/galeri.
9. Akun yang dinonaktifkan admin harus ditolak dengan pesan yang jelas.

## 6.2 Beranda dan Katalog PO Bus

1. Sistem harus menampilkan daftar PO Bus berstatus aktif pada beranda dan halaman katalog.
2. Setiap kartu PO Bus harus menampilkan minimal nama, logo/foto utama, kategori, jumlah seat, jumlah unit, jumlah fasilitas, dan tarif per hari.
3. Sistem harus mendukung pencarian berdasarkan nama PO Bus, alamat, atau nomor plat.
4. Sistem harus mendukung filter kategori **Big Bus** dan **Medium Bus**.
5. API harus mendukung filter tambahan `min_capacity`, `max_capacity`, `min_price`, dan `max_price` untuk kebutuhan klien lain.
6. Halaman detail harus menampilkan galeri foto, video (bila ada), logo, deskripsi, fasilitas, alamat, kontak reservasi, ketentuan sewa, ketentuan pembayaran, dan tarif.
7. Video unggahan harus diputar otomatis tanpa suara dan berulang; bila tidak tersedia, foto utama menjadi fallback.
8. Tautan Google Drive atau URL `.mp4`/`.webm` harus diimpor ke penyimpanan lokal agar dapat diputar sebagai hero; tautan halaman lain seperti YouTube dibuka di browser.
9. Sistem harus menampilkan keadaan kosong, galat, dan pemuatan yang informatif.

## 6.3 Ketersediaan dan Reservasi

1. Sistem harus menyediakan endpoint ketersediaan yang menerima `start_date` dan `end_date` serta mengembalikan `unit_count`, `booked_units`, `available_units`, dan `available`.
2. Pesanan dengan status `pending`, `waiting_verification`, `confirmed`, dan `on_trip` harus dihitung sebagai unit terpakai.
3. Booking baru hanya boleh dibuat bila `booked_units < unit_count` pada rentang tanggal yang beririsan.
4. Tanggal mulai tidak boleh di masa lalu dan tanggal selesai tidak boleh sebelum tanggal mulai.
5. Pelanggan harus dapat memilih tujuan opsional; biaya tambahan tujuan dimasukkan ke total.
6. Pelanggan harus mengisi titik jemput; catatan bersifat opsional.
7. Server harus menghitung `days`, `unit_price`, `destination_fee`, `total_price`, `dp_percentage`, `dp_amount`, dan `remaining_amount`.
8. Kode pesanan harus unik dengan format `MPW-YYMMDD-XXXX`.
9. Pesanan baru harus berstatus `pending` dan mencatat riwayat status awal.
10. Sistem harus menolak pemesanan pada PO Bus yang tidak aktif atau tujuan yang tidak aktif.

## 6.4 Pembayaran

1. Sistem harus mendukung dua jenis pembayaran: **DP** dan **pelunasan**.
2. Nominal DP harus mengikuti persentase dari pengaturan aplikasi (default 50%) dan dihitung di server.
3. Pelunasan hanya boleh dilakukan setelah DP disetujui admin.
4. DP tidak boleh dibayar dua kali bila sudah ada DP yang disetujui.
5. Pembayaran manual harus menerima unggahan bukti transfer (JPG/PNG/WEBP sesuai validasi server) dengan batas 8 MB.
6. Bukti manual harus disimpan, dihubungkan ke pesanan, dan berstatus `unverified` sampai admin memutuskan.
7. Admin harus dapat menyetujui atau menolak pembayaran; penolakan wajib disertai catatan.
8. Persetujuan DP harus mengubah pesanan menjadi `confirmed`; persetujuan pelunasan mempertahankan status dan menandai pesanan lunas.
9. Penolakan pembayaran harus mengembalikan pesanan ke `pending` bila tidak ada pembayaran lain yang menunggu verifikasi.
10. Sistem harus mendukung **Midtrans Snap sandbox** untuk pembayaran online, termasuk pembuatan transaksi, penyimpanan `snap_token`/`snap_redirect_url`, webhook notifikasi, dan sinkronisasi status.
11. Bila `MIDTRANS_SERVER_KEY` belum diisi, sistem harus menyediakan mode simulasi yang tetap mengubah status pembayaran dan pesanan.
12. Bukti manual yang diunggah harus menggantikan transaksi Midtrans yang belum dibayar untuk jenis pembayaran yang sama.

## 6.5 Invoice

1. Sistem harus membuat invoice PDF untuk pembayaran yang sudah **disetujui** (DP atau pelunasan).
2. Invoice harus memuat identitas perusahaan, tagline, nomor invoice, kode pesanan, data pelanggan, detail perjalanan, rincian biaya, jumlah dibayar, sisa, dan status pembayaran.
3. Invoice harus dapat dipratinjau, dicetak, dan dibagikan dari aplikasi.
4. Invoice harus dibuat di perangkat agar tetap tersedia tanpa endpoint tambahan.

## 6.6 Riwayat Pesanan dan Status

1. Pelanggan harus dapat melihat daftar pesanan miliknya, dengan filter semua/aktif/selesai.
2. Sistem harus menampilkan status terkini, kode pesanan, PO Bus, tanggal, total, DP, sisa, dan status pembayaran.
3. Sistem harus menampilkan timeline perubahan status dari `booking_status_histories`.
4. Pelanggan harus dapat membatalkan pesanan sesuai aturan: status `pending`, atau `waiting_verification` yang belum memiliki DP disetujui.
5. Pesanan dengan DP disetujui tidak boleh dibatalkan oleh pelanggan.
6. Admin harus dapat membatalkan pesanan dengan aturan yang sama dan catatan opsional.
7. Daftar pesanan harus menyegarkan diri setelah pembuatan, pembayaran, atau pembatalan tanpa polling.

## 6.7 Panel Admin Flutter

1. Admin harus melihat dasbor berisi statistik total PO Bus, total pesanan, pesanan aktif, pembayaran menunggu verifikasi, pendapatan terverifikasi, dan status operasional PO Bus.
2. Admin harus dapat mencari dan memfilter PO Bus berdasarkan status dan kategori.
3. Admin harus dapat menambah, mengubah, dan menghapus PO Bus.
4. Form PO Bus harus mencakup nama, kategori, jumlah seat, jumlah unit, fasilitas, deskripsi, alamat, kontak, video, ketentuan, ketentuan pembayaran, tarif, status, dan urutan tampil.
5. Admin harus dapat mengunggah logo, beberapa foto, dan video; foto pertama otomatis menjadi foto utama.
6. PO Bus yang memiliki riwayat pesanan tidak boleh dihapus; admin harus menonaktifkannya.
7. Admin harus dapat mencari dan memfilter pesanan berdasarkan status.
8. Admin harus dapat melihat detail pesanan, riwayat pembayaran, dan riwayat status.
9. Admin harus dapat mengonfirmasi, memulai perjalanan, menyelesaikan, dan membatalkan pesanan sesuai transisi yang valid.
10. Admin harus dapat mencari dan memfilter pembayaran, melihat pratinjau bukti, serta menyetujui atau menolak dengan catatan.
11. Admin harus dapat mengubah pengaturan perusahaan, kontak, alamat, warna aksen, persentase DP, dan rekening bank.

## 6.8 Panel Admin Web (Filament)

1. Panel harus dapat diakses di `/admin` dan hanya untuk pengguna berperan admin.
2. Panel harus menyediakan resource PO Bus dengan CRUD, unggah foto, logo, video, fasilitas, tarif, status, dan field PO Bus.
3. Panel harus menyediakan resource Tujuan dengan nama, biaya tambahan, dan status aktif.
4. Panel harus menyediakan resource Pesanan dengan daftar, detail, dan aksi konfirmasi/mulai/selesai/batal.
5. Panel harus menyediakan resource Pembayaran dengan pratinjau bukti dan aksi setujui/tolak.
6. Panel harus menyediakan pengaturan aplikasi satu record.
7. Perubahan dari panel harus langsung terlihat di aplikasi karena memakai database dan media yang sama.

## 6.9 API dan Integrasi Data

1. FastAPI harus menyediakan REST di `/api` dan GraphQL di `/graphql` serta alias `/api/graphql`.
2. REST harus menyediakan dokumentasi Swagger UI, ReDoc, dan OpenAPI.
3. Semua endpoint yang memerlukan otorisasi harus memakai `Authorization: Bearer <token>`.
4. Endpoint admin harus mengembalikan `403` untuk pengguna non-admin.
5. API harus mengembalikan JSON yang konsisten dengan kode status HTTP yang tepat.
6. API harus menyediakan health check yang membedakan kondisi API dan database.
7. API harus menyajikan media melalui `/storage` dan membentuk URL berdasarkan host permintaan bila `PUBLIC_BASE_URL` belum diatur.
8. Laravel harus menyediakan API cadangan dengan path yang sama untuk autentikasi, katalog, booking, pembayaran, dan admin.
9. GraphQL harus menyediakan query `settings`, `buses`, `bus`, `destinations`, `me`, `bookings`, `booking`, `bookingAvailability`, `adminDashboard`, `adminBookings`, `adminPayments`, `adminBuses`, dan `adminSettings`.
10. GraphQL harus menyediakan mutation autentikasi, booking, pembayaran, dan aksi admin.

## 6.10 Tema, Preferensi, dan Status Server

1. Pengguna harus dapat memilih mode terang, gelap, atau ikuti sistem.
2. Pengguna harus dapat memilih satu dari delapan preset aksen: Violet, Biru, Sian, Hijau, Amber, Oranye, Merah, dan Pink.
3. Warna aksen default harus mengikuti pengaturan admin; pengguna dapat memilih override per perangkat.
4. Preferensi tema harus tersimpan di perangkat dan bertahan setelah aplikasi dibuka ulang.
5. Halaman status server harus menampilkan status API, database, dan Midtrans, beserta latensi dan versi MySQL.
6. Pengguna harus dapat mengubah alamat server dari halaman login atau halaman status server.

## 6.11 Penanganan Kesalahan dan Kondisi Sistem

1. Sistem harus menampilkan indikator pemuatan saat mengambil data.
2. Sistem harus menampilkan pesan informatif saat data kosong atau pencarian tidak menemukan hasil.
3. Sistem harus menangani timeout, kegagalan jaringan, dan respons `4xx`/`5xx` tanpa menutup aplikasi secara paksa.
4. Sistem harus menampilkan pesan validasi per field bila input tidak valid.
5. Sistem harus mencegah aksi ganda pada tombol yang sedang memproses.
6. Sistem harus menyediakan tombol coba lagi pada keadaan galat.

# 7. Persyaratan Non-Fungsional

## 7.1 Keamanan Data

- Password harus di-hash dengan **Argon2id**; hash bcrypt lama tetap dapat diverifikasi.
- Token akses harus berupa **JWT** yang ditandatangani dengan `JWT_SECRET`; masa berlaku default 24 jam dan dapat dikonfigurasi.
- Token perangkat harus disimpan di **flutter_secure_storage**, bukan penyimpanan biasa.
- Endpoint admin harus dilindungi pemeriksaan peran di API dan panel.
- Kredensial database, kunci Midtrans, `JWT_SECRET`, dan client ID Google harus berada di `.env` dan tidak di-commit.
- Unggahan harus divalidasi berdasarkan tipe dan ukuran; batas foto/logo 8 MB dan video 50 MB.
- CORS harus dapat dikonfigurasi melalui `CORS_ORIGINS`.
- Webhook Midtrans harus diverifikasi menggunakan signature key.

## 7.2 Privasi dan Penggunaan Data

- Sistem hanya mengumpulkan data yang diperlukan: nama, email, telepon, avatar, dan data transaksi.
- Data pembayaran dan bukti transfer hanya diakses oleh pelanggan pemilik pesanan dan admin.
- Pesanan milik pengguna lain harus mengembalikan `403`.
- Data sensitif tidak boleh ditampilkan di log publik atau pesan galat.

## 7.3 Kinerja

- Target waktu tanggap endpoint standar adalah **di bawah 500 ms** pada lingkungan pengembangan.
- Aplikasi harus menghindari jank saat menggulir katalog dan memuat gambar; gambar didekode sesuai ukuran tampil.
- Efek visual berat harus dibatasi; lapisan kaca menggunakan satu layer bersama dan animasi ambient berjalan sekitar 10 fps.
- APK release Android dibatasi pada `arm64-v8a` untuk menekan ukuran (sekitar 22,5 MB) tanpa mengubah UI.
- Build release menggunakan R8, resource shrinker, dan obfuscation.

## 7.4 Keandalan

- Aplikasi harus menangani koneksi terputus, timeout, database tidak responsif, dan konflik jadwal.
- API health check harus membalas `503` bila database tidak dapat dihubungi.
- Migrasi harus idempoten; `db-init` tidak boleh menghapus data yang sudah ada.
- Pembayaran Midtrans harus memiliki fallback sinkronisasi bila webhook tidak sampai.
- Mode simulasi harus tetap berfungsi saat kunci Midtrans belum tersedia.

## 7.5 Usability dan UI/UX

- Antarmuka harus konsisten, intuitif, dan responsif pada berbagai ukuran layar.
- Font utama adalah **Plus Jakarta Sans**.
- Tema default adalah gelap/AMOLED, tetapi pengguna dapat memilih terang atau ikuti sistem.
- Warna aksen harus konsisten di seluruh komponen dan dapat disesuaikan.
- Navigasi utama pelanggan: Beranda, PO Bus, Pesanan, Profil.
- Navigasi admin: Dasbor, PO Bus, Pesanan, Pembayaran.
- Aksi destruktif harus meminta konfirmasi.

## 7.6 Kompatibilitas

- Android menjadi target utama, termasuk perangkat fisik melalui USB (`adb reverse`) dan emulator (`10.0.2.2`).
- Aplikasi harus berjalan di web dan Linux desktop untuk demonstrasi.
- Tata letak harus diuji pada lebar layar sempit (misalnya 430 px) dan perangkat dengan kepadatan berbeda.
- Build Android release menggunakan JDK 21 dan target `arm64-v8a`.

## 7.7 Pemeliharaan

- Kode Flutter harus dipisahkan berdasarkan fitur (`auth`, `bookings`, `buses`, `home`, `profile`, `admin`, `shell`) dan lapisan (`core`, `models`, `services`, `state`, `shared`).
- API harus dipisahkan menjadi router, schema, service, serializer, security, dan model.
- Perubahan skema database harus melalui migrasi (Alembic/Laravel).
- Kode harus memiliki pengujian otomatis untuk alur kritis.
- Dokumentasi API harus dihasilkan dari kode (OpenAPI/GraphQL).

## 7.8 Integritas Transaksi dan Status

- Status pesanan harus mengikuti state machine yang terdokumentasi.
- Setiap perubahan status harus dicatat pada `booking_status_histories`.
- Status pembayaran hanya boleh `unverified`, `approved`, atau `rejected`.
- Aksi admin pada pembayaran yang sudah diproses harus ditolak.
- Foreign key dan indeks harus menjaga integritas relasi serta mempercepat query ketersediaan.

## 7.9 Ketersediaan dan Deployment

- FastAPI harus dapat dijalankan langsung (`api/run.sh`) atau melalui Docker Compose.
- Laravel/Filament harus dapat dijalankan di port 80 (dengan alias host) atau port lain sebagai fallback.
- MySQL portable harus berjalan di `127.0.0.1:3307` dan dipakai bersama.
- Adminer tersedia di port `8081` untuk inspeksi database.
- Lingkungan pengujian harus dapat direproduksi dari README dan skrip yang tersedia.

## 7.10 Pencadangan dan Pemulihan

- Kode sumber dikelola dengan Git.
- Database harus memiliki prosedur pencadangan berkala.
- Berkas media (foto, logo, video, bukti pembayaran) harus ikut dicadangkan.
- Konfigurasi `.env` harus didokumentasikan melalui `.env.example`.

## 7.11 Dokumentasi dan Kepatuhan Akademik

- README harus memuat cara menjalankan aplikasi, backend, panel admin, dan pengujian.
- Dokumen BRD dan PRD harus konsisten dengan implementasi.
- Hasil pengujian harus dicatat dan dapat direproduksi.
- Proyek harus dapat didemonstrasikan secara utuh pada lingkungan lokal.

# 8. Arsitektur Tingkat Tinggi

## 8.1 Diagram Arsitektur

<div class="diagram flow">
  <div class="node client">
    <strong>Flutter Client</strong><br>
    Pelanggan + Admin in-app<br>
    Android / Web / Linux
  </div>
  <div class="flow-arrow">▼&nbsp; HTTPS · JSON / GraphQL</div>
  <div class="node api">
    <strong>FastAPI</strong><br>
    REST <code>/api</code> + GraphQL <code>/graphql</code><br>
    JWT · booking · payment · media
  </div>
  <div class="flow-split">
    <div class="flow-col">
      <div class="flow-arrow">▼&nbsp; SQLAlchemy / Alembic</div>
      <div class="node db">
        <strong>MySQL 8.4 · <code>myparwis</code></strong><br>
        Satu database bersama<br>
        ditambah media di <code>/storage</code>
      </div>
      <div class="flow-arrow">▲&nbsp; Eloquent · database &amp; media yang sama</div>
      <div class="node admin">
        <strong>Laravel 13 + Filament V3</strong><br>
        Panel admin web <code>/admin</code><br>
        API cadangan Sanctum
      </div>
    </div>
    <div class="flow-col">
      <div class="flow-arrow">▼&nbsp; HTTPS API</div>
      <div class="node external">
        <strong>Midtrans</strong><br>
        Snap · notification<br>
        status API
      </div>
      <div class="flow-arrow">▼&nbsp; verifikasi ID token</div>
      <div class="node external">
        <strong>Google Sign-In</strong><br>
        tokeninfo · audience<br>
        email terverifikasi
      </div>
    </div>
  </div>
</div>

<p class="figure-caption">Gambar 8.1 — Arsitektur konseptual MyParwis. Panah menunjukkan arah ketergantungan: Flutter memanggil FastAPI, FastAPI mengakses MySQL serta layanan Midtrans/Google, dan Laravel/Filament berbagi database serta media yang sama. Laravel tidak terhubung langsung ke Midtrans.</p>

## 8.2 Aplikasi Mobile (Flutter)

Aplikasi Flutter menggunakan pendekatan **feature-first** dengan lapisan berikut:

- **`core/`** — konfigurasi API, HTTP client, penyimpanan token, tema, utilitas format.
- **`models/`** — representasi data `AppUser`, `AppSettings`, `Bus`, `Destination`, `Booking`, `Payment`, dan model admin.
- **`services/`** — klien API per domain: autentikasi, pengaturan, katalog, booking, admin, health, Google.
- **`state/`** — `AppState` sebagai `ChangeNotifier` untuk sesi, pengaturan, tema, aksen, dan sinyal perubahan booking.
- **`features/`** — halaman dan widget per domain: auth, home, buses, bookings, profile, status, admin, shell, splash.
- **`shared/`** — widget umum seperti kartu PO Bus, tampilan foto/logo, avatar, navigasi mengambang, dan komponen kaca.

Alur data umum:

1. Widget memanggil service melalui `AppState`.
2. Service mengirim request HTTP dengan token Bearer.
3. Respons JSON dipetakan ke model.
4. `AppState` memberi notifikasi perubahan.
5. Widget membangun ulang bagian yang bergantung pada data tersebut.

## 8.3 FastAPI

FastAPI adalah API utama dengan struktur:

| Lapisan | Tanggung jawab |
| --- | --- |
| `routers/` | Endpoint REST: `auth`, `public`, `bookings`, `payments`, `admin` |
| `schemas.py` | Validasi payload dengan Pydantic |
| `services/` | Logika booking, pengaturan, Midtrans, penyimpanan, impor video |
| `models.py` | Model SQLAlchemy |
| `serializers.py` | Bentuk respons JSON dan URL media |
| `security.py` | JWT, Argon2/bcrypt, otorisasi admin |
| `graphql/schema.py` | Skema Strawberry GraphQL |
| `alembic/` | Migrasi database |
| `main.py` | Aplikasi, CORS, exception handler, dokumentasi, static media |

## 8.4 Laravel dan Filament

Laravel menjalankan panel admin web dan API cadangan:

- **Filament Resources** untuk PO Bus, Tujuan, Pesanan, Pembayaran, dan Pengaturan Aplikasi.
- **Middleware** `EnsureUserIsAdmin` untuk API admin.
- **Service** `BookingService`, `MidtransService`, dan `BusVideoImporter`.
- **Model Eloquent** yang memetakan tabel yang sama dengan FastAPI.
- **Sanctum** untuk API cadangan; FastAPI tetap memakai JWT.

## 8.5 Database

MySQL menyimpan seluruh data persisten. Tabel inti dijelaskan pada Bagian 9. FastAPI dan Laravel memakai database yang sama; perbedaan ORM tidak mengubah skema. Migrasi Laravel dan Alembic harus dijaga agar tidak saling bertentangan.

## 8.6 Integrasi Eksternal

| Integrasi | Mekanisme |
| --- | --- |
| Midtrans Snap | Membuat transaksi, menyimpan token/redirect URL, membuka halaman Snap, menerima webhook, dan sinkronisasi status |
| Google Sign-In | Verifikasi ID token ke `oauth2.googleapis.com/tokeninfo`, pencocokan `aud`, issuer, dan email terverifikasi |
| Google Drive/URL video | Mengunduh video yang diizinkan ke `bus-videos/` agar dapat diputar sebagai hero |
| Google Maps/WhatsApp/Instagram | Tautan kontak dibuka melalui `url_launcher` |

## 8.7 Topologi Deployment

| Layanan | Port | Keterangan |
| --- | --- | --- |
| FastAPI | `8000` | REST, GraphQL, dokumentasi, media |
| Laravel/Filament | `80` atau `8001` | Panel admin web dan API cadangan |
| MySQL portable | `3307` | Database bersama |
| Adminer | `8081` | Inspeksi database melalui browser |
| Flutter | — | Android, web, atau Linux desktop |

## 8.8 Alur Autentikasi dan Otorisasi

1. Pengguna mengirim kredensial ke `POST /api/auth/login` atau ID token ke `POST /api/auth/google`.
2. Server memverifikasi kredensial/token dan menerbitkan JWT.
3. Aplikasi menyimpan token di `flutter_secure_storage`.
4. Setiap request menyertakan `Authorization: Bearer <token>`.
5. Server memvalidasi tanda tangan, masa berlaku, dan pengguna.
6. Untuk endpoint admin, server memeriksa `role == admin`; bila bukan admin, kembalikan `403`.

# 9. Model Data

## 9.1 Tabel `users`

| Field | Tipe | Keterangan |
| --- | --- | --- |
| `id` | BIGINT PK | Identitas pengguna |
| `name` | VARCHAR(255) | Nama lengkap |
| `email` | VARCHAR(255) UNIQUE | Identitas login |
| `phone` | VARCHAR(30) NULL | Nomor telepon |
| `role` | VARCHAR(255) | `customer` atau `admin` |
| `is_active` | BOOLEAN | Status akun |
| `avatar_path` | VARCHAR(255) NULL | Path foto profil |
| `google_id` | VARCHAR(64) NULL UNIQUE | ID akun Google |
| `email_verified_at` | TIMESTAMP NULL | Waktu verifikasi email |
| `password` | VARCHAR(255) | Hash Argon2/bcrypt |
| `remember_token` | VARCHAR(100) NULL | Token remember |
| `created_at`, `updated_at` | TIMESTAMP | Audit waktu |

## 9.2 Tabel `buses`

| Field | Tipe | Keterangan |
| --- | --- | --- |
| `id` | BIGINT PK | Identitas PO Bus |
| `name` | VARCHAR(255) | Nama PO Bus |
| `slug` | VARCHAR(255) UNIQUE | Slug unik |
| `plate_number` | VARCHAR(255) NULL | Nomor plat (internal) |
| `category` | VARCHAR(255) | `big_bus` atau `medium_bus` |
| `capacity` | INT | Jumlah seat: 50/59 (Big Bus) atau 30 (Medium Bus) |
| `unit_count` | INT | Jumlah unit tersedia |
| `facilities` | JSON NULL | Daftar fasilitas |
| `description` | TEXT NULL | Deskripsi |
| `address` | TEXT NULL | Alamat |
| `whatsapp`, `instagram`, `email`, `facebook`, `official_link` | VARCHAR | Kontak reservasi |
| `video_url`, `video_path` | VARCHAR | Video eksternal/lokal |
| `logo_path` | VARCHAR(255) NULL | Logo PO Bus |
| `terms`, `payment_terms` | TEXT NULL | Ketentuan sewa/pembayaran |
| `price_per_day` | DECIMAL(15,2) | Tarif harian |
| `status` | VARCHAR(255) | `active`, `maintenance`, `inactive` |
| `sort_order` | INT | Urutan tampil |
| `created_at`, `updated_at` | TIMESTAMP | Audit waktu |

## 9.3 Tabel `bus_photos`

| Field | Tipe | Keterangan |
| --- | --- | --- |
| `id` | BIGINT PK | Identitas foto |
| `bus_id` | BIGINT FK | Relasi ke `buses` (cascade delete) |
| `path` | VARCHAR(255) | Path berkas |
| `is_primary` | BOOLEAN | Foto utama |
| `sort_order` | INT | Urutan galeri |
| `created_at`, `updated_at` | TIMESTAMP | Audit waktu |

## 9.4 Tabel `destinations`

| Field | Tipe | Keterangan |
| --- | --- | --- |
| `id` | BIGINT PK | Identitas tujuan |
| `name` | VARCHAR(255) | Nama tujuan |
| `slug` | VARCHAR(255) UNIQUE | Slug unik |
| `additional_price` | DECIMAL(15,2) | Biaya tambahan |
| `is_active` | BOOLEAN | Status aktif |
| `created_at`, `updated_at` | TIMESTAMP | Audit waktu |

## 9.5 Tabel `bookings`

| Field | Tipe | Keterangan |
| --- | --- | --- |
| `id` | BIGINT PK | Identitas pesanan |
| `code` | VARCHAR(255) UNIQUE | Kode `MPW-YYMMDD-XXXX` |
| `user_id` | BIGINT FK | Pemilik pesanan |
| `bus_id` | BIGINT FK | PO Bus |
| `destination_id` | BIGINT FK NULL | Tujuan opsional |
| `start_date`, `end_date` | DATE | Rentang sewa |
| `pickup_point` | VARCHAR(255) | Titik jemput |
| `notes` | TEXT NULL | Catatan |
| `days` | INT | Durasi hari |
| `unit_price` | DECIMAL(15,2) | Tarif per hari saat transaksi |
| `destination_fee` | DECIMAL(15,2) | Biaya tujuan |
| `total_price` | DECIMAL(15,2) | Total |
| `dp_percentage` | INT | Persentase DP |
| `dp_amount` | DECIMAL(15,2) | Nominal DP |
| `remaining_amount` | DECIMAL(15,2) | Sisa pelunasan |
| `status` | VARCHAR(255) | Status state machine |
| `cancelled_at`, `completed_at` | TIMESTAMP NULL | Waktu pembatalan/penyelesaian |
| `created_at`, `updated_at` | TIMESTAMP | Audit waktu |

Indeks: `(bus_id, start_date, end_date)` untuk ketersediaan dan `(user_id, status)` untuk daftar pesanan.

## 9.6 Tabel `payments`

| Field | Tipe | Keterangan |
| --- | --- | --- |
| `id` | BIGINT PK | Identitas pembayaran |
| `booking_id` | BIGINT FK | Relasi ke `bookings` |
| `type` | VARCHAR(255) | `dp` atau `settlement` |
| `amount` | DECIMAL(15,2) | Nominal |
| `provider` | VARCHAR(255) | `manual` atau `midtrans` |
| `provider_order_id` | VARCHAR(255) NULL UNIQUE | Order ID Midtrans |
| `snap_token` | VARCHAR(255) NULL | Token Snap |
| `snap_redirect_url` | TEXT NULL | URL halaman Snap |
| `proof_path` | VARCHAR(255) NULL | Bukti transfer manual |
| `status` | VARCHAR(255) | `unverified`, `approved`, `rejected` |
| `note` | TEXT NULL | Catatan verifikasi |
| `verified_by` | BIGINT FK NULL | Admin verifikator |
| `verified_at` | TIMESTAMP NULL | Waktu verifikasi |
| `paid_at` | TIMESTAMP NULL | Waktu pembayaran |
| `created_at`, `updated_at` | TIMESTAMP | Audit waktu |

## 9.7 Tabel `booking_status_histories`

| Field | Tipe | Keterangan |
| --- | --- | --- |
| `id` | BIGINT PK | Identitas riwayat |
| `booking_id` | BIGINT FK | Relasi ke `bookings` |
| `status` | VARCHAR(255) | Status baru |
| `note` | TEXT NULL | Catatan perubahan |
| `changed_by` | BIGINT FK NULL | Pengguna yang mengubah |
| `created_at`, `updated_at` | TIMESTAMP | Audit waktu |

## 9.8 Tabel `app_settings`

| Field | Tipe | Keterangan |
| --- | --- | --- |
| `id` | BIGINT PK | Identitas pengaturan |
| `company_name` | VARCHAR(255) | Nama perusahaan |
| `tagline` | VARCHAR(255) | Tagline |
| `description` | TEXT NULL | Deskripsi |
| `logo_path`, `hero_path` | VARCHAR(255) NULL | Media brand |
| `whatsapp`, `instagram`, `address` | VARCHAR | Kontak |
| `accent_color` | VARCHAR(7) | Warna aksen, default `#7C3AED` |
| `dp_percentage` | INT | Persentase DP, default 50 |
| `bank_name`, `bank_account_number`, `bank_account_name` | VARCHAR | Rekening transfer |
| `created_at`, `updated_at` | TIMESTAMP | Audit waktu |

## 9.9 Tabel Pendukung

- `personal_access_tokens` — kompatibilitas token Sanctum lama.
- `cache`, `jobs`, `sessions` — tabel infrastruktur Laravel.
- `migrations` / `alembic_version` — riwayat migrasi.

## 9.10 Relasi Utama

- `users` 1—N `bookings`
- `buses` 1—N `bookings`
- `buses` 1—N `bus_photos`
- `destinations` 1—N `bookings`
- `bookings` 1—N `payments`
- `bookings` 1—N `booking_status_histories`
- `users` 1—N `payments` (sebagai verifikator)
- `users` 1—N `booking_status_histories` (sebagai pengubah)

## 9.11 Aturan Integritas

1. `bookings.bus_id` menggunakan `RESTRICT` agar PO Bus yang memiliki pesanan tidak terhapus.
2. `bookings.user_id`, `payments.booking_id`, dan `booking_status_histories.booking_id` menggunakan `CASCADE`.
3. `bookings.destination_id` menggunakan `SET NULL` bila tujuan dihapus.
4. `payments.provider_order_id` unik untuk mencegah duplikasi transaksi Midtrans.
5. Status pesanan dan pembayaran divalidasi di lapisan aplikasi, bukan hanya di database.

# 10. Alur Proses Bisnis

## 10.1 Alur Pelanggan

1. Pengguna membuka aplikasi; splash memulihkan sesi dan mengambil pengaturan.
2. Pengguna mendaftar atau masuk dengan email/password atau Google.
3. Pengguna diarahkan ke beranda dan dapat menjelajahi tujuan populer serta PO Bus pilihan.
4. Pengguna membuka katalog, mencari, atau memfilter kategori Big Bus/Medium Bus.
5. Pengguna membuka detail PO Bus untuk melihat foto, video, fasilitas, kontak, ketentuan, dan tarif.
6. Pengguna menekan **Pesan PO Bus** dan memilih rentang tanggal.
7. Aplikasi memeriksa ketersediaan unit pada rentang tersebut.
8. Pengguna memilih tujuan opsional, mengisi titik jemput dan catatan, lalu melihat ringkasan biaya.
9. Pengguna membuat pesanan; server menghitung total, DP, dan sisa, lalu membuat kode pesanan.
10. Pengguna memilih pembayaran online Midtrans atau transfer manual untuk DP.
11. Setelah pembayaran manual diunggah, pesanan masuk ke `waiting_verification`; setelah Midtrans berhasil, status disinkronkan.
12. Admin memverifikasi pembayaran; DP yang disetujui mengubah pesanan menjadi `confirmed`.
13. Pengguna melunasi sisa pembayaran; pelunasan yang disetujui menandai pesanan lunas.
14. Pengguna dapat mencetak/membagikan invoice untuk pembayaran yang disetujui.
15. Admin memulai perjalanan (`on_trip`) dan menyelesaikan pesanan (`completed`).
16. Pengguna memantau seluruh perubahan melalui timeline status dan riwayat pembayaran.

## 10.2 Alur Administrator

1. Admin masuk melalui aplikasi Flutter atau panel web Filament.
2. Admin melihat dasbor statistik dan daftar pekerjaan yang menunggu verifikasi.
3. Admin mengelola PO Bus: menambah, mengubah, mengunggah logo/foto/video, mengatur fasilitas, tarif, dan status.
4. Admin mengelola tujuan dan biaya tambahan.
5. Admin memantau pesanan masuk, mencari berdasarkan kode/nama/PO Bus, dan memfilter status.
6. Admin membuka detail pesanan dan memeriksa bukti pembayaran.
7. Admin menyetujui atau menolak pembayaran; penolakan disertai catatan.
8. Admin mengubah status pesanan sesuai alur: konfirmasi → mulai perjalanan → selesai, atau pembatalan bila diizinkan.
9. Admin mengubah pengaturan perusahaan, kontak, warna aksen, DP, dan rekening bank.
10. Perubahan langsung terlihat di aplikasi pelanggan karena database dan media dipakai bersama.

## 10.3 State Machine Pesanan

<div class="diagram state">
  <div class="state-row">
    <div class="state">pending</div>
    <div class="state-arrow">→</div>
    <div class="state">waiting_verification</div>
    <div class="state-arrow">→</div>
    <div class="state">confirmed</div>
    <div class="state-arrow">→</div>
    <div class="state">on_trip</div>
    <div class="state-arrow">→</div>
    <div class="state">completed</div>
  </div>
  <div class="state-note">pending / waiting_verification → <strong>cancelled</strong> (sesuai aturan DP)</div>
</div>

<p class="figure-caption">Gambar 10.1 — State machine pesanan MyParwis.</p>

| Status | Label UI | Makna | Pemblokir ketersediaan |
| --- | --- | --- | --- |
| `pending` | Pending | Pesanan dibuat, menunggu pembayaran DP | Ya |
| `waiting_verification` | Menunggu Verifikasi | Bukti pembayaran diunggah, menunggu admin | Ya |
| `confirmed` | Dikonfirmasi | DP disetujui atau pesanan dikonfirmasi admin | Ya |
| `on_trip` | Berjalan | Perjalanan sedang berlangsung | Ya |
| `completed` | Selesai | Perjalanan selesai | Tidak |
| `cancelled` | Dibatalkan | Pesanan dibatalkan | Tidak |

## 10.4 Aturan Pembayaran dan Pembatalan

- DP default 50% dari total, dapat diubah admin melalui `app_settings.dp_percentage`.
- Pelunasan hanya dapat dibayar setelah DP disetujui.
- DP yang sudah disetujui tidak dapat dibayar ulang.
- Pembayaran manual yang menunggu verifikasi tidak dapat digantikan oleh transaksi Midtrans baru untuk jenis yang sama sampai diproses.
- Pembayaran manual baru dapat menggantikan transaksi Midtrans yang belum dibayar.
- Pembatalan pelanggan diizinkan pada `pending`, atau `waiting_verification` yang belum memiliki DP disetujui.
- Pembatalan admin mengikuti aturan yang sama dan dapat disertai catatan.
- Pesanan yang sudah `confirmed` atau `on_trip` tidak dapat dibatalkan melalui alur biasa.

# 11. Teknologi

| Komponen | Teknologi | Fungsi Utama |
| --- | --- | --- |
| Aplikasi mobile | Flutter 3.50.2, Dart 3.14 | Antarmuka pelanggan dan admin in-app |
| State management | Provider, ChangeNotifier | Sinkronisasi state sesi, tema, dan data |
| HTTP client | `http` | Request JSON dan multipart |
| Penyimpanan token | `flutter_secure_storage` | Token JWT yang aman |
| Preferensi | `shared_preferences` | Tema, aksen, alamat server |
| Media | `image_picker`, `file_picker`, `cached_network_image`, `video_player`, `fvp` | Unggah dan tampilan media |
| Pembayaran | `webview_flutter`, Midtrans Snap | Halaman pembayaran online |
| Invoice | `pdf`, `printing` | Pembuatan, pratinjau, cetak, bagikan |
| Autentikasi | `google_sign_in` | Login Google |
| API utama | FastAPI, SQLAlchemy 2, Strawberry GraphQL, Alembic | REST, GraphQL, migrasi |
| Keamanan API | PyJWT, pwdlib/Argon2, bcrypt | Token dan hash password |
| Panel admin web | Laravel 13.45, Filament 3.3.61, Sanctum | CRUD dan verifikasi |
| Database | MySQL 8.4.5 | Penyimpanan relasional |
| Deployment | Docker Compose, Adminer, skrip shell | Reproduksibilitas lingkungan |
| Pengujian | `flutter test`, `pytest`, `php artisan test` | Verifikasi otomatis |
| Version control | Git | Riwayat perubahan |

# 12. Asumsi

1. Data awal PO Bus, tujuan, tarif, dan akun admin tersedia melalui seeder atau input manual.
2. Pengguna memiliki perangkat Android atau lingkungan web/desktop yang kompatibel dengan Flutter.
3. Pengguna memiliki koneksi internet yang cukup stabil untuk mengakses API.
4. Pembayaran manual menggunakan transfer bank dan bukti digital; pembayaran online menggunakan Midtrans sandbox.
5. Pengembang mengerjakan proyek secara individual dalam satu semester.
6. Lingkungan pengembangan memiliki PHP 8.3, Python 3.12, Flutter 3.50, MySQL 8.4, dan JDK 21 untuk build Android.
7. Panel Filament dan FastAPI dijalankan pada mesin yang sama atau dapat menjangkau database yang sama.
8. Midtrans sandbox memerlukan koneksi internet dan, untuk webhook, URL publik/tunnel.
9. Nama “MyParwis” dapat berubah berdasarkan evaluasi akademik.
10. Proyek ditujukan untuk kebutuhan akademik, bukan layanan komersial skala besar.

# 13. Risiko dan Mitigasi

| Risiko | Dampak | Mitigasi |
| --- | --- | --- |
| Integrasi Flutter dan API gagal | Data katalog/pesanan tidak tampil | Kontrak API jelas, dokumentasi OpenAPI, penanganan galat, pengujian service |
| Double-booking | Dua pelanggan memesan unit yang sama | Validasi `unit_count`, status pemblokir, indeks tanggal, transaksi database |
| Webhook Midtrans tidak sampai | Status pembayaran tidak berubah | Endpoint sync status, mode simulasi, tombol muat ulang |
| Kunci Midtrans/Google belum diisi | Fitur online tidak aktif | Mode simulasi dan pesan konfigurasi yang jelas |
| Bukti pembayaran terlalu besar | Unggah gagal | Kompresi gambar di klien, batas 8 MB, pesan validasi |
| Video 50 MB membebani perangkat | Pemutaran lambat | Batas ukuran, impor lokal, fallback foto, `video_player`/`fvp` |
| Database tidak responsif | Aplikasi error | Health check `503`, pesan ramah, timeout, tombol coba lagi |
| Perbedaan skema FastAPI/Laravel | Data tidak konsisten | Migrasi terkoordinasi, baseline, `db-init` idempoten, pengujian |
| Kredensial terekspos | Akses tidak sah | `.env`, `.env.example`, `.gitignore`, tidak commit rahasia |
| Layar sempit/overflow | UI tidak nyaman | Widget responsif, pengujian 430 px, `IntrinsicHeight`, `Flexible` |
| Build Android gagal | Tidak dapat didemonstrasikan | JDK 21, arm64-v8a, dokumentasi build, obfuscation |
| Waktu pengembangan terbatas | Fitur tidak selesai | Prioritas MVP, iterasi bertahap, fitur lanjutan didokumentasikan |

# 14. Kriteria Penerimaan

## 14.1 Aplikasi Pelanggan

1. Aplikasi dapat dijalankan pada Android, web, atau Linux desktop.
2. Pengguna dapat registrasi, login email/password, dan login Google (bila dikonfigurasi).
3. Pengguna dapat melihat beranda, katalog, detail PO Bus, dan tujuan.
4. Pengguna dapat mencari dan memfilter PO Bus berdasarkan kategori.
5. Pengguna dapat melihat ketersediaan unit pada rentang tanggal.
6. Pengguna dapat membuat pesanan dengan tanggal, tujuan, titik jemput, dan catatan.
7. Total, DP, dan sisa pelunasan dihitung benar oleh server.
8. Pengguna dapat membayar DP/pelunasan melalui Midtrans atau transfer manual.
9. Pengguna dapat mengunggah bukti transfer dan melihat status verifikasi.
10. Pengguna dapat melihat riwayat pesanan, timeline status, dan membatalkan sesuai aturan.
11. Pengguna dapat melihat, mencetak, dan membagikan invoice PDF.
12. Pengguna dapat mengubah tema, aksen, avatar, dan alamat server.
13. Aplikasi menampilkan loading, empty state, dan pesan galat yang ramah.

## 14.2 Panel Admin

1. Admin dapat masuk ke panel Flutter dan panel Filament.
2. Pelanggan tidak dapat mengakses endpoint/panel admin.
3. Admin dapat mengelola PO Bus, foto, logo, video, dan status.
4. Admin dapat mengelola tujuan dan biaya tambahan.
5. Admin dapat melihat, mencari, dan memfilter pesanan.
6. Admin dapat menyetujui/menolak pembayaran dengan catatan.
7. Admin dapat mengonfirmasi, memulai, menyelesaikan, dan membatalkan pesanan sesuai aturan.
8. Admin dapat mengubah pengaturan aplikasi dan melihat efeknya di aplikasi.
9. PO Bus dengan riwayat pesanan tidak dapat dihapus.

## 14.3 Backend, API, dan Database

1. FastAPI menyediakan REST dan GraphQL yang dapat diakses.
2. Dokumentasi OpenAPI, ReDoc, dan GraphiQL tersedia.
3. Endpoint health membedakan kondisi API dan database.
4. JWT dan Argon2id bekerja; token Sanctum lama tetap diterima.
5. Endpoint admin mengembalikan `403` untuk non-admin.
6. Ketersediaan menghitung unit dan status pemblokir dengan benar.
7. Pembayaran manual dan Midtrans mengubah status pesanan sesuai aturan.
8. Invoice hanya dibuat untuk pembayaran yang disetujui.
9. Database menyimpan relasi dengan foreign key dan indeks.
10. Media dapat diakses melalui `/storage`.

## 14.4 Dokumentasi dan Deployment

1. README memuat cara menjalankan Flutter, FastAPI, Laravel/Filament, dan Docker.
2. `.env.example` tersedia untuk konfigurasi.
3. Migrasi dapat dijalankan ulang tanpa merusak data.
4. Aplikasi dapat didemonstrasikan secara utuh di lingkungan lokal.
5. Dokumen BRD/PRD konsisten dengan implementasi.

## 14.5 Hasil Verifikasi Saat Ini

| Pemeriksaan | Hasil |
| --- | --- |
| `flutter test` | **36 test lulus** |
| `pytest` (FastAPI) | **26 test lulus** |
| `php artisan test` | **45 test lulus / 243 assertion** |
| `flutter analyze` | 0 error / 0 warning (info deprecation lama) |
| `flutter build web` | Sukses |
| `flutter build apk --release` | Sukses, sekitar 22,5 MB, arm64-v8a |
| E2E pelanggan | Login → katalog → booking → pembayaran → invoice |
| E2E admin | Verifikasi pembayaran → status pesanan → pengaturan |

# 15. Use Case

## 15.1 Aktor dan Use Case

| Aktor | Use Case | Penjelasan |
| --- | --- | --- |
| Pelanggan | Registrasi dan login | Membuat akun, masuk dengan email/password atau Google |
| Pelanggan | Menjelajahi beranda | Melihat hero, tujuan populer, dan PO Bus pilihan |
| Pelanggan | Mencari dan memfilter PO Bus | Mencari berdasarkan nama/alamat/plat dan filter kategori |
| Pelanggan | Melihat detail PO Bus | Melihat foto, video, fasilitas, kontak, ketentuan, tarif |
| Pelanggan | Memeriksa ketersediaan | Memilih tanggal dan melihat unit tersedia |
| Pelanggan | Membuat pesanan | Mengisi tanggal, tujuan, titik jemput, catatan |
| Pelanggan | Membayar DP | Transfer manual atau Midtrans Snap |
| Pelanggan | Melunasi pesanan | Membayar sisa setelah DP disetujui |
| Pelanggan | Mengunggah bukti | Mengirim bukti transfer dari kamera/galeri |
| Pelanggan | Memantau status | Melihat timeline dan riwayat pembayaran |
| Pelanggan | Mencetak invoice | Pratinjau, cetak, bagikan PDF |
| Pelanggan | Membatalkan pesanan | Sesuai aturan status dan DP |
| Pelanggan | Mengelola profil | Avatar, tema, aksen, status server, logout |
| Administrator | Login admin | Masuk ke panel Flutter atau Filament |
| Administrator | Mengelola PO Bus | CRUD, foto, logo, video, fasilitas, tarif, status |
| Administrator | Mengelola tujuan | CRUD tujuan dan biaya tambahan |
| Administrator | Mengelola pesanan | Cari, filter, detail, konfirmasi, mulai, selesai, batal |
| Administrator | Memverifikasi pembayaran | Setujui/tolak bukti dengan catatan |
| Administrator | Mengelola pengaturan | Brand, kontak, aksen, DP, rekening |
| Administrator | Memantau dasbor | Statistik, pembayaran tertunda, pesanan terbaru |

## 15.2 Catatan Otorisasi

- Seluruh use case administrator memerlukan token dengan peran `admin`.
- Panel Filament membatasi akses melalui `canAccessPanel`.
- API admin membatasi akses melalui dependency `get_admin_user` dan middleware `EnsureUserIsAdmin`.
- Pelanggan hanya dapat mengakses pesanan dan pembayaran miliknya sendiri.

# Lampiran A. Batasan Penelitian dan Pengembangan

1. Proyek dikerjakan secara individual dalam satu semester mata kuliah Pemrograman Mobile.
2. Fokus utama adalah reservasi dan pengelolaan PO Bus pariwisata melalui aplikasi Flutter, API FastAPI, dan panel admin Laravel/Filament.
3. Data awal PO Bus dan tujuan diinput melalui seeder atau panel admin.
4. Pembayaran online memakai Midtrans **sandbox**; pembayaran manual tetap tersedia.
5. Pelacakan GPS, chat, push notification, ulasan, dan multi-bahasa tidak termasuk versi ini.
6. Android menjadi target utama; web dan Linux desktop dipakai untuk demonstrasi dan pengujian.
7. Nama “MyParwis” dapat disesuaikan berdasarkan evaluasi.
8. Kriteria keberhasilan dapat disesuaikan dengan rubrik dosen pengampu.
9. Klaim manfaat didasarkan pada efisiensi alur digital dibandingkan proses manual, bukan klaim komersial skala besar.

# Lampiran B. Endpoint Utama

| Method | Endpoint | Keterangan |
| --- | --- | --- |
| GET | `/api/health` | Status API dan database |
| GET | `/api/settings` | Pengaturan publik |
| GET | `/api/buses` | Katalog PO Bus (search, category, capacity, price) |
| GET | `/api/buses/{id}` | Detail PO Bus |
| GET | `/api/buses/{id}/availability` | Ketersediaan unit |
| GET | `/api/destinations` | Daftar tujuan aktif |
| POST | `/api/auth/register` | Registrasi |
| POST | `/api/auth/login` | Login JWT |
| POST | `/api/auth/google` | Login Google |
| GET | `/api/users/me` | Profil pengguna |
| POST | `/api/users/me/avatar` | Unggah avatar |
| DELETE | `/api/users/me/avatar` | Hapus avatar |
| POST | `/api/logout` | Logout |
| GET | `/api/bookings` | Daftar pesanan pengguna |
| POST | `/api/bookings` | Buat pesanan |
| GET | `/api/bookings/{code}` | Detail pesanan |
| POST | `/api/bookings/{code}/cancel` | Batalkan pesanan |
| POST | `/api/bookings/{code}/payments` | Unggah bukti manual |
| POST | `/api/bookings/{code}/payments/snap` | Buat transaksi Midtrans |
| POST | `/api/bookings/{code}/payments/{id}/simulate` | Simulasi pembayaran |
| POST | `/api/bookings/{code}/payments/{id}/sync` | Sinkronisasi status Midtrans |
| POST | `/api/payments/midtrans/notification` | Webhook Midtrans |
| GET | `/api/admin/dashboard` | Statistik admin |
| GET | `/api/admin/bookings` | Daftar pesanan admin |
| GET | `/api/admin/bookings/{code}` | Detail pesanan admin |
| POST | `/api/admin/bookings/{code}/confirm` | Konfirmasi |
| POST | `/api/admin/bookings/{code}/start-trip` | Mulai perjalanan |
| POST | `/api/admin/bookings/{code}/complete` | Selesaikan |
| POST | `/api/admin/bookings/{code}/cancel` | Batalkan |
| GET | `/api/admin/payments` | Daftar pembayaran |
| POST | `/api/admin/payments/{id}/approve` | Setujui pembayaran |
| POST | `/api/admin/payments/{id}/reject` | Tolak pembayaran |
| GET | `/api/admin/buses` | Daftar PO Bus admin |
| POST | `/api/admin/buses` | Tambah PO Bus |
| PUT | `/api/admin/buses/{id}` | Ubah PO Bus |
| DELETE | `/api/admin/buses/{id}` | Hapus PO Bus |
| POST | `/api/admin/buses/{id}/photos` | Unggah foto |
| DELETE | `/api/admin/buses/{id}/photos/{photo}` | Hapus foto |
| POST | `/api/admin/buses/{id}/photos/{photo}/primary` | Jadikan foto utama |
| POST | `/api/admin/buses/{id}/video` | Unggah video |
| DELETE | `/api/admin/buses/{id}/video` | Hapus video |
| POST | `/api/admin/buses/{id}/logo` | Unggah logo |
| DELETE | `/api/admin/buses/{id}/logo` | Hapus logo |
| GET | `/api/admin/settings` | Pengaturan admin |
| PUT | `/api/admin/settings` | Simpan pengaturan |

# Lampiran C. Catatan untuk Revisi Berikutnya

1. Tambahkan notifikasi push/in-app untuk perubahan status pesanan dan pengingat pelunasan.
2. Pertimbangkan alur refund dan pembatalan otomatis dengan pencatatan keuangan.
3. Tambahkan laporan ekspor (CSV/PDF) untuk pendapatan dan operasional.
4. Evaluasi kebutuhan multi-bahasa dan multi-mata uang.
5. Pertimbangkan ulasan/rating PO Bus dengan moderasi.
6. Tambahkan pemantauan performa endpoint dan log audit tingkat lanjut.
7. Finalisasi rubrik penilaian dan umpan balik dosen pengampu.
