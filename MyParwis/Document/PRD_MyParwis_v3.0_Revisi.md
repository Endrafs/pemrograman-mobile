# Catatan Revisi Dokumen

Dokumen ini merupakan **revisi sinkronisasi** dari *Product Requirement Document (PRD) MyParwis versi 2.0*. Isi dokumen disesuaikan dengan implementasi aktual aplikasi Flutter, API FastAPI, panel admin Laravel/Filament, skema MySQL, serta hasil pengujian yang tercatat pada repositori proyek.

| Item | Keterangan |
| --- | --- |
| Versi dokumen | **3.0 — Revisi Sinkronisasi Implementasi** |
| Tanggal revisi | 16 Desember 2026 |
| Status | Final revisi untuk peninjauan akademik |
| Platform utama | Android (Flutter), dengan dukungan web dan Linux desktop |
| Arsitektur klien | Feature-first + Provider/ChangeNotifier + service layer |
| Backend | FastAPI (REST + GraphQL) dan Laravel 13.45 + Filament 3.3.61 |
| Database | MySQL 8.4.5, satu basis data bersama |

## Ringkasan Perubahan dari Versi 2.0

| Aspek | PRD v2.0 (rencana awal) | Implementasi saat ini (v3.0) |
| --- | --- | --- |
| Arsitektur klien | MVP (Model-View-Presenter) | Feature-first, Provider/ChangeNotifier, service layer |
| Backend | Laravel headless | FastAPI sebagai API utama; Laravel/Filament sebagai panel admin dan API cadangan |
| Autentikasi | Sanctum | JWT + Argon2id, kompatibilitas Sanctum, login Google |
| Panel admin | In-app saja | Panel Flutter in-app dan panel web Filament |
| Pembayaran | Transfer manual | Transfer manual + Midtrans Snap sandbox + mode simulasi |
| Inventaris | Bus tunggal | PO Bus dengan kategori, jumlah unit, foto, logo, video, kontak, ketentuan |
| Biaya | Tarif harian | Tarif × durasi + biaya tujuan, DP, pelunasan, invoice |
| Status | Pending/Confirmed/Completed/Cancelled | Enam status dengan riwayat dan aturan transisi |
| Tema | Pure Black AMOLED merah | Terang/gelap/ikuti sistem, 8 preset aksen, default gelap |
| Platform | Android saja | Android utama, web/Linux desktop, struktur iOS |
| Pengujian | Manual | 36 test Flutter, 26 test FastAPI, 45 test Laravel |

# 1. Pendahuluan

## 1.1 Latar Belakang Produk

Penyewaan bus pariwisata masih banyak dilakukan melalui percakapan manual: pelanggan menghubungi agen, menanyakan ketersediaan, menegosiasikan harga, lalu mengirim bukti transfer. Pola ini menimbulkan latensi, risiko jadwal ganda, dan kesulitan melacak status pembayaran.

MyParwis dirancang sebagai **platform reservasi PO Bus pariwisata** yang menyatukan katalog, ketersediaan, pemesanan, pembayaran, verifikasi, dan pelaporan status dalam satu ekosistem digital. Aplikasi pelanggan dibangun dengan Flutter; API utama menggunakan FastAPI; panel admin web menggunakan Laravel dan Filament; seluruh data disimpan di MySQL.

Produk ini merupakan **MVP fungsional** yang telah mencakup alur utama dari hulu ke hilir: pelanggan menemukan PO Bus, memesan, membayar DP, melunasi, dan mendapatkan invoice; admin mengelola armada, memverifikasi pembayaran, dan mengubah status perjalanan.

## 1.2 Definisi Produk

MyParwis adalah sistem aplikasi seluler untuk **penyewaan tiket dan manajemen reservasi bus pariwisata** berbahasa Indonesia. Sistem terdiri atas:

1. **Aplikasi pelanggan (Flutter)** — katalog PO Bus, reservasi, pembayaran, riwayat, invoice, profil, dan pengaturan tampilan.
2. **Panel admin Flutter** — dasbor, pengelolaan PO Bus, pesanan, pembayaran, dan pengaturan.
3. **Panel admin web Filament** — pengelolaan data yang lebih intensif melalui browser.
4. **API FastAPI** — REST dan GraphQL, autentikasi JWT, logika booking, pembayaran, media, dan integrasi Midtrans.
5. **API Laravel cadangan** — endpoint setara dengan Sanctum untuk kompatibilitas dan panel admin.
6. **Database MySQL** — penyimpanan relasional bersama untuk seluruh komponen.

Produk ini **bukan** aplikasi e-commerce tiket bus antarkota dengan kursi bernomor. Objek transaksi adalah **penyewaan unit PO Bus** untuk rentang tanggal tertentu, dengan jumlah unit sebagai kapasitas.

## 1.3 Tujuan Dokumen

PRD ini menjadi acuan teknis untuk:

- memahami kebutuhan pengguna dan prioritas fitur;
- mendokumentasikan spesifikasi fungsional, aturan validasi, dan alur bisnis;
- menyelaraskan BRD dengan implementasi;
- menjadi dasar pengujian, evaluasi, dan pengembangan lanjutan;
- memudahkan pembaca (dosen, penguji, pengembang lain) memahami perilaku sistem.

## 1.4 Target Pengguna

| Pengguna | Deskripsi |
| --- | --- |
| **Pelanggan (Customer)** | Individu atau kelompok yang ingin menyewa bus pariwisata. Menggunakan aplikasi Flutter untuk mencari PO Bus, memesan, membayar, dan memantau status. |
| **Administrator (Admin)** | Pengelola atau agen PO Bus. Menggunakan panel Flutter atau Filament untuk mengelola armada, pesanan, pembayaran, dan pengaturan. |
| **Mahasiswa/Pengembang** | Saelendra Farell Syahbana. Mengembangkan, menguji, mendokumentasikan, dan mendemonstrasikan proyek. |

## 1.5 Ruang Lingkup Dokumen

PRD mencakup:

- fitur pelanggan dan admin yang sudah diimplementasikan;
- aturan bisnis dan validasi;
- kontrak API utama;
- model data ringkas;
- kebutuhan non-fungsional;
- kriteria penerimaan dan hasil pengujian;
- rencana pengembangan lanjutan.

PRD tidak merinci desain visual per piksel; detail visual mengacu pada implementasi dan dokumentasi `docs/`.

## 1.6 Glosarium

| Istilah | Arti |
| --- | --- |
| **PO Bus** | Perusahaan/agen pemilik armada bus pariwisata; juga menjadi entitas katalog utama. |
| **Big Bus** | Kategori bus dengan pilihan 50 atau 59 seat. |
| **Medium Bus** | Kategori bus dengan 30 seat. |
| **Unit** | Satu kendaraan fisik dalam satu PO Bus; `unit_count` menentukan kapasitas booking paralel. |
| **DP** | Uang muka, default 50% dari total. |
| **Pelunasan** | Sisa pembayaran setelah DP. |
| **Snap** | Halaman pembayaran Midtrans. |
| **JWT** | JSON Web Token untuk autentikasi. |
| **State machine** | Aturan perpindahan status pesanan. |

# 2. Tujuan Produk

## 2.1 Tujuan Pengguna

1. Menemukan PO Bus yang sesuai berdasarkan kategori, kapasitas, fasilitas, dan harga.
2. Melihat informasi armada secara lengkap dan transparan sebelum memesan.
3. Memeriksa ketersediaan unit pada rentang tanggal secara instan.
4. Membuat pesanan tanpa harus bernegosiasi manual.
5. Membayar DP dan pelunasan melalui transfer manual atau Midtrans.
6. Memantau status pesanan dan riwayat pembayaran secara real-time.
7. Mendapatkan invoice PDF yang dapat dicetak atau dibagikan.
8. Mengelola profil, tema, dan alamat server sesuai kebutuhan.
9. Bagi admin: mengelola armada, pesanan, pembayaran, dan pengaturan dari satu tempat.

## 2.2 Tujuan Pengembang

1. Menerapkan pengembangan aplikasi Flutter secara mandiri.
2. Menerapkan arsitektur feature-first dengan service layer dan state management yang jelas.
3. Membangun API REST dan GraphQL yang terdokumentasi.
4. Mengelola database relasional dengan migrasi.
5. Mengimplementasikan autentikasi JWT, Argon2id, dan Google Sign-In.
6. Mengintegrasikan Midtrans Snap sandbox dengan fallback manual.
7. Menyediakan panel admin Flutter dan Filament.
8. Menghasilkan build Android, web, dan desktop yang stabil.
9. Menyusun pengujian otomatis dan dokumentasi teknis.

## 2.3 Indikator Keberhasilan Produk

| No. | Indikator | Kriteria Keberhasilan |
| --- | --- | --- |
| 1 | Aplikasi pelanggan | Halaman inti (beranda, katalog, detail, reservasi, pesanan, profil) dapat dibuka dan mengambil data dari API. |
| 2 | Autentikasi dan RBAC | Pelanggan dan admin mendapat tampilan/hak akses berbeda berdasarkan token dan peran. |
| 3 | Katalog PO Bus | Data PO Bus aktif tampil lengkap dengan foto, logo, video, fasilitas, dan tarif. |
| 4 | Ketersediaan multi-unit | Booking ditolak saat unit habis dan diterima selama unit tersedia. |
| 5 | Reservasi | Total, DP, dan sisa pelunasan dihitung benar oleh server. |
| 6 | Pembayaran manual | Bukti dapat diunggah, diverifikasi, ditolak, dan status pesanan berubah sesuai aturan. |
| 7 | Midtrans | Transaksi Snap dapat dibuat, disinkronkan, dan diakhiri dengan status yang benar. |
| 8 | Invoice | Invoice PDF tersedia untuk pembayaran yang disetujui. |
| 9 | Riwayat status | Timeline status dan riwayat pembayaran tampil konsisten. |
| 10 | Panel admin | Admin dapat mengelola PO Bus, pesanan, pembayaran, dan pengaturan. |
| 11 | Tema | Terang/gelap/sistem dan 8 aksen berfungsi serta tersimpan. |
| 12 | Dokumentasi | README, OpenAPI, GraphiQL, dan dokumen proyek tersedia. |
| 13 | Pengujian | Test Flutter, FastAPI, dan Laravel lulus. |

# 3. Persona Pengguna

## 3.1 Persona Pelanggan

| Atribut | Keterangan |
| --- | --- |
| Nama persona | Rian Pratama |
| Peran | Pelanggan yang ingin menyewa bus pariwisata secara praktis dan transparan |
| Perangkat | Smartphone Android; kadang membuka versi web di laptop |
| Tingkat teknologi | Menengah |
| Kebutuhan utama | Katalog transparan, ketersediaan cepat, pembayaran mudah, status jelas |
| Motivasi | Menyelesaikan reservasi tanpa menelepon agen berulang kali |
| Kendala | Koneksi tidak stabil, bukti transfer besar, takut jadwal bentrok |
| Tujuan | Memesan bus, membayar, dan mendapatkan kepastian jadwal dalam satu alur |

**Kebutuhan spesifik:**

- melihat foto, video, fasilitas, dan tarif sebelum memesan;
- memastikan tanggal tidak bentrok;
- memilih tujuan dan titik jemput;
- membayar DP lalu pelunasan;
- melihat status verifikasi dan sisa tagihan;
- mencetak invoice.

## 3.2 Persona Administrator

| Atribut | Keterangan |
| --- | --- |
| Nama persona | Budi Santoso |
| Peran | Pengelola/agen PO Bus |
| Perangkat | Smartphone Android untuk verifikasi cepat; laptop untuk panel Filament |
| Tingkat teknologi | Menengah ke atas |
| Kebutuhan utama | CRUD armada, verifikasi pembayaran, kontrol status pesanan |
| Motivasi | Mengurangi human error dan mempercepat operasional |
| Kendala | Bukti pembayaran menumpuk, data armada tersebar |
| Tujuan | Mengelola operasional dari satu dashboard yang konsisten |

**Kebutuhan spesifik:**

- menambah/mengubah PO Bus, foto, logo, video, fasilitas, tarif;
- melihat pesanan dan pembayaran yang menunggu;
- menyetujui/menolak pembayaran dengan catatan;
- mengubah status perjalanan;
- mengatur brand, DP, dan rekening;
- bekerja dari HP maupun browser.

## 3.3 Persona Pengembang

| Atribut | Keterangan |
| --- | --- |
| Nama | Saelendra Farell Syahbana |
| Peran | Mahasiswa/pengembang tunggal |
| Kebutuhan | Lingkungan pengembangan yang reproducible, dokumentasi, pengujian, dan demonstrasi |
| Tujuan | Menyelesaikan proyek tepat waktu dengan kualitas yang dapat dipertanggungjawabkan |

# 4. User Story

| ID | Aktor | User Story | Manfaat | Prioritas | Status |
| --- | --- | --- | --- | --- | --- |
| US-01 | Pelanggan | Sebagai pelanggan, saya ingin mendaftar akun baru agar dapat mengakses sistem reservasi. | Akun pribadi dan sesi aman | High | Selesai |
| US-02 | Pelanggan | Sebagai pelanggan, saya ingin masuk dengan email/password atau Google agar akses lebih cepat. | Kenyamanan login | High | Selesai |
| US-03 | Pelanggan | Sebagai pelanggan, saya ingin melihat beranda dengan tujuan populer dan PO Bus pilihan agar mudah mulai menjelajah. | Orientasi awal | High | Selesai |
| US-04 | Pelanggan | Sebagai pelanggan, saya ingin mencari PO Bus berdasarkan nama/alamat agar menemukan armada yang tepat. | Efisiensi pencarian | High | Selesai |
| US-05 | Pelanggan | Sebagai pelanggan, saya ingin memfilter PO Bus berdasarkan kategori Big Bus/Medium Bus. | Sesuai kebutuhan kapasitas | High | Selesai |
| US-06 | Pelanggan | Sebagai pelanggan, saya ingin melihat detail PO Bus dengan foto, video, fasilitas, kontak, dan ketentuan. | Keputusan yang yakin | High | Selesai |
| US-07 | Pelanggan | Sebagai pelanggan, saya ingin memeriksa ketersediaan unit pada tanggal tertentu. | Menghindari bentrok jadwal | High | Selesai |
| US-08 | Pelanggan | Sebagai pelanggan, saya ingin memilih tanggal, tujuan, titik jemput, dan catatan saat memesan. | Reservasi mandiri | High | Selesai |
| US-09 | Pelanggan | Sebagai pelanggan, saya ingin melihat rincian total, DP, dan sisa sebelum memesan. | Transparansi biaya | High | Selesai |
| US-10 | Pelanggan | Sebagai pelanggan, saya ingin membayar DP melalui Midtrans atau transfer manual. | Fleksibilitas pembayaran | High | Selesai |
| US-11 | Pelanggan | Sebagai pelanggan, saya ingin mengunggah bukti transfer dari kamera/galeri. | Pembayaran manual yang mudah | High | Selesai |
| US-12 | Pelanggan | Sebagai pelanggan, saya ingin melunasi sisa pembayaran setelah DP disetujui. | Penyelesaian transaksi | High | Selesai |
| US-13 | Pelanggan | Sebagai pelanggan, saya ingin melihat riwayat pembayaran dan timeline status. | Visibilitas dan kepercayaan | High | Selesai |
| US-14 | Pelanggan | Sebagai pelanggan, saya ingin mencetak/membagikan invoice PDF. | Bukti transaksi | Medium | Selesai |
| US-15 | Pelanggan | Sebagai pelanggan, saya ingin membatalkan pesanan sesuai aturan. | Kontrol atas pesanan | Medium | Selesai |
| US-16 | Pelanggan | Sebagai pelanggan, saya ingin mengubah foto profil, tema, dan warna aksen. | Personalisasi | Medium | Selesai |
| US-17 | Pelanggan | Sebagai pelanggan, saya ingin melihat status server dan mengubah alamat server. | Troubleshooting mandiri | Medium | Selesai |
| US-18 | Admin | Sebagai admin, saya ingin melihat dasbor statistik dan pekerjaan yang menunggu. | Prioritas kerja | High | Selesai |
| US-19 | Admin | Sebagai admin, saya ingin mengelola PO Bus beserta foto, logo, video, dan status. | Inventaris akurat | High | Selesai |
| US-20 | Admin | Sebagai admin, saya ingin mengelola tujuan dan biaya tambahan. | Fleksibilitas paket | Medium | Selesai |
| US-21 | Admin | Sebagai admin, saya ingin mencari/filter pesanan dan melihat detailnya. | Supervisi cepat | High | Selesai |
| US-22 | Admin | Sebagai admin, saya ingin menyetujui/menolak pembayaran dengan catatan. | Verifikasi finansial | High | Selesai |
| US-23 | Admin | Sebagai admin, saya ingin mengubah status pesanan (konfirmasi, mulai, selesai, batal). | Kontrol operasional | High | Selesai |
| US-24 | Admin | Sebagai admin, saya ingin mengatur brand, kontak, aksen, DP, dan rekening. | Konsistensi identitas | Medium | Selesai |
| US-25 | Admin | Sebagai admin, saya ingin mengelola data melalui panel web Filament. | Pekerjaan intensif di browser | Medium | Selesai |
| US-26 | Pengembang | Sebagai pengembang, saya ingin API terdokumentasi dan dapat diuji. | Maintainability | Medium | Selesai |

# 5. Product Backlog

| ID | Fitur | Deskripsi | Prioritas | Iterasi | Status |
| --- | --- | --- | --- | --- | --- |
| PB-01 | Skema database | Tabel users, buses, bus_photos, destinations, bookings, payments, booking_status_histories, app_settings | High | 1 | Selesai |
| PB-02 | Autentikasi | Registrasi, login, logout, JWT, Argon2id, RBAC | High | 1 | Selesai |
| PB-03 | Panel admin dasar | Filament resource PO Bus, tujuan, pengaturan | High | 1 | Selesai |
| PB-04 | Katalog PO Bus | Daftar, detail, foto, logo, video, fasilitas, tarif | High | 2 | Selesai |
| PB-05 | Pencarian dan filter | Search nama/alamat/plat, filter kategori, filter API capacity/price | Medium | 2 | Selesai |
| PB-06 | Ketersediaan | Endpoint availability dan validasi `unit_count` | High | 2 | Selesai |
| PB-07 | Reservasi | Form tanggal, tujuan, titik jemput, catatan, kode pesanan | High | 2 | Selesai |
| PB-08 | Perhitungan biaya | Durasi, total, DP, sisa pelunasan di server | High | 2 | Selesai |
| PB-09 | Pembayaran manual | Unggah bukti DP/pelunasan, verifikasi admin | High | 3 | Selesai |
| PB-10 | Riwayat pesanan | Daftar, filter, timeline status, pembatalan | High | 3 | Selesai |
| PB-11 | Dasbor admin | Statistik, pembayaran tertunda, pesanan terbaru | High | 3 | Selesai |
| PB-12 | Admin PO Bus | CRUD, foto, logo, video, hapus dengan pengamanan | High | 3 | Selesai |
| PB-13 | Admin pesanan | Cari/filter/detail/aksi status | High | 3 | Selesai |
| PB-14 | Admin pembayaran | Cari/filter/detail/setujui/tolak | High | 3 | Selesai |
| PB-15 | Admin pengaturan | Brand, kontak, aksen, DP, rekening | Medium | 3 | Selesai |
| PB-16 | Tema | Terang/gelap/sistem, 8 aksen, penyimpanan preferensi | Medium | 3 | Selesai |
| PB-17 | Invoice PDF | Pratinjau, cetak, bagikan | Medium | 4 | Selesai |
| PB-18 | Midtrans Snap | Transaksi, WebView, sync, webhook, simulasi | High | 4 | Selesai |
| PB-19 | Google Sign-In | Verifikasi ID token dan penautan akun | Medium | 4 | Selesai |
| PB-20 | GraphQL | Query dan mutation utama | Medium | 4 | Selesai |
| PB-21 | Docker Compose | API + Adminer + MySQL portable | Medium | 4 | Selesai |
| PB-22 | Status server | API, database, Midtrans, ubah alamat | Medium | 4 | Selesai |
| PB-23 | Multi-platform | Build web dan Linux desktop | Low | 4 | Selesai |
| PB-24 | Pengujian otomatis | Flutter, pytest, Laravel | High | 5 | Selesai |
| PB-25 | Dokumentasi | README, OpenAPI, docs, BRD/PRD | High | 5 | Selesai |
| PB-26 | Push notification | Notifikasi status dan pengingat | Low | 6 | Rencana |
| PB-27 | GPS dan chat | Pelacakan dan komunikasi real-time | Low | 6 | Rencana |
| PB-28 | Ulasan/rating | Umpan balik publik | Low | 6 | Rencana |

# 6. Rencana Iterasi dan MVP

## 6.1 Iterasi Pengembangan

| Iterasi | Fokus | Hasil |
| --- | --- | --- |
| **1 — Fondasi** | Skema database, autentikasi, panel admin, katalog dasar | Database, API auth/katalog, Filament, aplikasi login/beranda/katalog |
| **2 — Booking dan pembayaran manual** | Ketersediaan, reservasi, DP/pelunasan, verifikasi admin | Alur booking end-to-end dan panel verifikasi |
| **3 — UI/UX dan admin in-app** | Dasbor, PO Bus, pesanan, pembayaran, tema, invoice | Panel admin Flutter, liquid glass, invoice PDF |
| **4 — Integrasi lanjutan** | Midtrans, Google, GraphQL, Docker, status server, multi-platform | Pembayaran online, login Google, deployment |
| **5 — Stabilisasi** | Pengujian, perbaikan bug, dokumentasi, rilis | Test suite, build APK/web, dokumentasi |

## 6.2 Definisi MVP

MVP MyParwis mencakup:

1. Autentikasi dan RBAC pelanggan/admin.
2. Katalog PO Bus dengan kategori, foto, logo, video, fasilitas, tarif.
3. Ketersediaan berbasis jumlah unit.
4. Reservasi dengan tanggal, tujuan, titik jemput, catatan.
5. Perhitungan total, DP, dan sisa di server.
6. Pembayaran manual DP/pelunasan dan verifikasi admin.
7. Pembayaran online Midtrans sandbox.
8. Riwayat pesanan, timeline status, dan pembatalan.
9. Invoice PDF.
10. Panel admin Flutter dan Filament.
11. Tema dan pengaturan aplikasi.
12. API REST/GraphQL terdokumentasi.
13. Penanganan loading, empty, error, dan offline.

Fitur di luar MVP: push notification, GPS, chat, ulasan, multi-bahasa, refund otomatis, integrasi akuntansi.

## 6.3 Prioritas

- **High** — wajib agar alur reservasi dan pembayaran berfungsi.
- **Medium** — meningkatkan pengalaman, visibilitas, dan operasional.
- **Low** — fitur tambahan yang dapat ditunda.

# 7. Spesifikasi Fungsional

## 7.1 Autentikasi dan Akun

### 7.1.1 Registrasi

**Field:** nama, email, nomor telepon, password, konfirmasi password.

**Validasi:**

- nama wajib, maksimal 255 karakter;
- email valid dan unik;
- telepon wajib, maksimal 30 karakter;
- password minimal 8 karakter;
- konfirmasi harus sama;
- role default `customer`.

**Hasil:** akun dibuat, token JWT dikembalikan, pengguna diarahkan ke beranda.

### 7.1.2 Login

**Field:** email, password, `device_name` opsional.

**Alur:**

1. Aplikasi mengirim kredensial.
2. Server memverifikasi Argon2id (atau bcrypt lama).
3. Server menerbitkan JWT dengan `sub`, `iat`, `exp`, `role`, dan `jti`.
4. Aplikasi menyimpan token di `flutter_secure_storage`.
5. `AuthGate` mengarahkan admin ke dasbor, pelanggan ke `MainShell`.

**Masa berlaku:** default 1.440 menit (24 jam), dapat diubah melalui `JWT_ACCESS_TOKEN_MINUTES`.

### 7.1.3 Login Google

1. Aplikasi meminta ID token melalui `google_sign_in`.
2. Aplikasi mengirim token ke `POST /api/auth/google`.
3. Server memverifikasi ke `https://oauth2.googleapis.com/tokeninfo`.
4. Server memeriksa `aud` terhadap `GOOGLE_CLIENT_IDS`, issuer, dan `email_verified`.
5. Akun dicari berdasarkan `google_id` atau email; bila belum ada, akun dibuat.
6. Avatar Google disimpan di `users.avatar_path`.

Bila konfigurasi belum diisi, tombol tetap tampil tetapi menampilkan pesan bahwa login Google belum dikonfigurasi.

### 7.1.4 Profil dan Avatar

- Pengguna dapat mengunggah avatar dari kamera/galeri.
- Avatar disimpan dan ditampilkan melalui `avatar_url`.
- Pengguna dapat menghapus avatar.
- Avatar Google tetap menjadi default sampai pengguna menggantinya.

### 7.1.5 Logout

- Menghapus token dari perangkat.
- Bila token Sanctum, server mencabut token.
- Pengguna kembali ke halaman login.

### 7.1.6 Kasus Galat

| Kondisi | Perilaku |
| --- | --- |
| Email sudah terdaftar | Pesan validasi pada field email |
| Password salah | Pesan “kredensial tidak valid” |
| Token kedaluwarsa | `401`, aplikasi meminta login ulang |
| Akun nonaktif | `403` dengan pesan yang jelas |
| Google belum dikonfigurasi | Pesan konfigurasi, bukan crash |

## 7.2 Beranda dan Katalog

### 7.2.1 Beranda

- Sapaan pengguna dan tanggal.
- Pencarian yang membuka katalog.
- Hero brand dengan tagline dan CTA “Jelajahi PO Bus”.
- Tujuan populer (maksimal 6 data aktif).
- PO Bus pilihan.
- Navigasi bawah: Beranda, PO Bus, Pesanan, Profil.

### 7.2.2 Katalog

- Menampilkan PO Bus aktif.
- Kartu berisi logo/foto, nama, kategori, jumlah seat, jumlah unit, jumlah fasilitas, dan harga per hari.
- Pencarian dengan debounce.
- Filter kategori Big Bus/Medium Bus.
- Pull-to-refresh.
- Empty state dan error state dengan tombol coba lagi.

### 7.2.3 Filter API

| Parameter | Fungsi |
| --- | --- |
| `search` | Nama, alamat, atau plat |
| `category` | `big_bus` atau `medium_bus` |
| `min_capacity`, `max_capacity` | Rentang kapasitas |
| `min_price`, `max_price` | Rentang harga |

## 7.3 Detail PO Bus

- Hero video bila tersedia; autoplay, mute, loop; fallback foto utama.
- Logo di samping nama.
- Deskripsi dan fasilitas.
- Alamat.
- Kontak: WhatsApp, Instagram, email, Facebook, link resmi.
- Ketentuan sewa dan ketentuan pembayaran.
- Galeri foto.
- Tarif per hari, jumlah seat, jumlah unit.
- Tombol **Pesan PO Bus**.

**Perilaku video:**

- Video unggahan MP4/WebM maksimal 50 MB.
- Tautan Google Drive atau URL `.mp4`/`.webm` diimpor ke `bus-videos/`.
- Tautan halaman lain (misalnya YouTube) dibuka di browser.
- Bila berkas tidak ada, `video_url` dianggap null dan foto utama dipakai.

## 7.4 Ketersediaan dan Reservasi

### 7.4.1 Form Reservasi

| Field | Wajib | Keterangan |
| --- | --- | --- |
| Rentang tanggal | Ya | Tanggal mulai dan selesai |
| Tujuan | Tidak | Biaya tambahan bila ada |
| Titik jemput | Ya | Teks bebas |
| Catatan | Tidak | Maksimal 1.000 karakter |

### 7.4.2 Rumus Biaya

```
days = (end_date - start_date) + 1
total = (price_per_day × days) + destination_fee
dp = total × dp_percentage / 100
remaining = total - dp
```

Seluruh nilai dihitung di server. Nominal dari klien tidak dipercaya.

### 7.4.3 Aturan Ketersediaan

- Status pemblokir: `pending`, `waiting_verification`, `confirmed`, `on_trip`.
- `booked_units` = jumlah pesanan beririsan dengan status pemblokir.
- `available_units = max(unit_count - booked_units, 0)`.
- Booking diterima bila `available_units > 0`.
- Rentang tanggal beririsan bila `start_date <= end` dan `end_date >= start`.

### 7.4.4 Pembuatan Pesanan

- Kode unik `MPW-YYMMDD-XXXX`.
- Status awal `pending`.
- Riwayat status awal dicatat.
- Respons memuat detail pesanan, instruksi pembayaran, dan tagihan berikutnya.

### 7.4.5 Kasus Galat

| Kondisi | Pesan/Perilaku |
| --- | --- |
| Tanggal mulai di masa lalu | Validasi `start_date` |
| Tanggal selesai sebelum mulai | Validasi `end_date` |
| Unit habis | “PO Bus sudah dipesan penuh...” |
| PO Bus nonaktif | “PO Bus tidak tersedia...” |
| Tujuan nonaktif | “Tujuan tidak tersedia.” |
| Titik jemput kosong | Validasi field |

## 7.5 Pembayaran Manual

### 7.5.1 Jenis dan Nominal

- **DP** — `dp_amount`, hanya sekali.
- **Pelunasan** — `remaining_amount`, hanya setelah DP disetujui.

### 7.5.2 Unggah Bukti

- Sumber: kamera atau galeri.
- Kompresi gambar di klien (maksimal 1.600 px).
- Batas server 8 MB.
- Format JPG, PNG, atau WEBP sesuai validasi server.
- Bukti disimpan di `payment-proofs/`.

### 7.5.3 Status

| Status | Makna |
| --- | --- |
| `unverified` | Menunggu verifikasi admin |
| `approved` | Disetujui |
| `rejected` | Ditolak, dengan catatan |

### 7.5.4 Efek Verifikasi

- **DP disetujui** → pesanan `confirmed`.
- **Pelunasan disetujui** → pesanan tetap `confirmed`, ditandai lunas.
- **Ditolak** → bila tidak ada pembayaran lain yang menunggu, pesanan kembali `pending`.
- Pembayaran yang sudah diproses tidak dapat diproses ulang.

### 7.5.5 Penggantian Transaksi

- Bukti manual baru menggantikan transaksi Midtrans yang belum dibayar untuk jenis yang sama.
- Bukti manual yang masih `unverified` menghalangi transaksi Midtrans baru untuk jenis yang sama.

## 7.6 Pembayaran Midtrans

### 7.6.1 Konfigurasi

```dotenv
MIDTRANS_SERVER_KEY=SB-Mid-server-xxxxxxxx
MIDTRANS_CLIENT_KEY=SB-Mid-client-xxxxxxxx
MIDTRANS_IS_PRODUCTION=false
```

### 7.6.2 Alur

1. Pengguna memilih **Bayar Online • Midtrans Sandbox**.
2. Aplikasi memanggil `POST /api/bookings/{code}/payments/snap`.
3. Server membuat transaksi Snap dan mengembalikan `snap_redirect_url`.
4. Aplikasi membuka Snap di WebView (Android/iOS) atau browser (web/desktop).
5. Setelah selesai, aplikasi memanggil `POST /api/bookings/{code}/payments/{id}/sync`.
6. Server memanggil status API Midtrans dan menandai lunas bila `settlement` atau `capture` dengan `fraud_status=accept`.
7. Webhook `POST /api/payments/midtrans/notification` menjadi jalur utama; sync adalah fallback.

### 7.6.3 Mode Simulasi

Bila `MIDTRANS_SERVER_KEY` kosong:

- tombol membuka halaman simulasi;
- tersedia QRIS, BCA VA, dan GoPay;
- tombol “Simulasikan Pembayaran” memanggil endpoint simulate;
- status pembayaran dan pesanan berubah seperti transaksi nyata;
- detail simulasi berasal dari `data.simulation` di server.

### 7.6.4 Keamanan

- Signature webhook diverifikasi.
- `provider_order_id` unik.
- Kredensial hanya di `.env`.
- Status tidak dapat dimanipulasi dari klien.

## 7.7 Invoice

### 7.7.1 Pemicu

Invoice tersedia untuk pembayaran berstatus `approved` (DP atau pelunasan).

### 7.7.2 Isi

- Identitas perusahaan dan tagline.
- Nomor invoice dan kode pesanan.
- Data pelanggan.
- Detail perjalanan (PO Bus, tanggal, tujuan, titik jemput).
- Rincian biaya.
- Jumlah dibayar dan sisa.
- Status pembayaran.
- Footer halaman.

### 7.7.3 Aksi

- Pratinjau di aplikasi.
- Cetak.
- Bagikan sebagai PDF.

Invoice dibuat di perangkat menggunakan paket `pdf` dan `printing`; tidak memerlukan endpoint server.

## 7.8 Riwayat Pesanan dan Status

### 7.8.1 Daftar

- Filter Semua, Aktif, Selesai.
- Menampilkan kode, PO Bus, tanggal, total, status, dan tagihan berikutnya.
- Pull-to-refresh.
- Penyegaran otomatis setelah aksi melalui `bookingChanges`.

### 7.8.2 Detail

- Kartu status.
- Ringkasan perjalanan.
- Rincian biaya.
- Instruksi pembayaran.
- Riwayat pembayaran dengan pratinjau bukti.
- Timeline status.
- Tombol batal bila diizinkan.
- Tombol invoice untuk pembayaran disetujui.

### 7.8.3 Pembatalan

| Status | Pelanggan | Admin |
| --- | --- | --- |
| `pending` | Boleh | Boleh |
| `waiting_verification` tanpa DP disetujui | Boleh | Boleh |
| `waiting_verification` dengan DP disetujui | Tidak | Tidak |
| `confirmed` | Tidak | Tidak |
| `on_trip` | Tidak | Tidak |
| `completed` | Tidak | Tidak |
| `cancelled` | Tidak | Tidak |

## 7.9 Profil, Tema, dan Status Server

### 7.9.1 Profil

- Nama, email, telepon, avatar.
- Tombol ubah/hapus avatar.
- Kontak perusahaan.
- DP standar.
- Tentang aplikasi.
- Logout dengan konfirmasi.

### 7.9.2 Tema

- Mode: Terang, Gelap, Ikuti sistem.
- Delapan preset aksen: Violet, Biru, Sian, Hijau, Amber, Oranye, Merah, Pink.
- Default mengikuti `app_settings.accent_color` (`#7C3AED`).
- Override per perangkat disimpan di `shared_preferences`.
- Tombol “Pulihkan warna admin”.

### 7.9.3 Status Server

- **API** — online/offline, kode HTTP, latensi.
- **Database** — terhubung/tidak, versi MySQL.
- **Midtrans** — aktif/simulasi.
- Ubah alamat server.
- Muat ulang/tarik ke bawah.

## 7.10 Panel Admin Flutter

### 7.10.1 Dasbor

- Sapaan dan tanggal.
- Kartu statistik 2×2: total PO Bus, total pesanan, menunggu verifikasi, pendapatan terverifikasi.
- Menu cepat.
- Status operasional PO Bus: aktif, perawatan, nonaktif.
- Daftar perlu verifikasi.
- Pesanan terbaru.

### 7.10.2 PO Bus

- Pencarian nama/alamat.
- Filter status dan kategori dengan hitungan.
- Kartu PO Bus.
- Form lengkap: nama, kategori, seat, unit, fasilitas, deskripsi, alamat, kontak, video, ketentuan, ketentuan pembayaran, tarif, status, urutan.
- Unggah logo, beberapa foto, video.
- Foto pertama otomatis utama.
- Hapus dengan pengamanan riwayat pesanan.

### 7.10.3 Pesanan

- Pencarian kode/pelanggan/PO Bus.
- Filter status dengan hitungan.
- Detail pesanan, pembayaran, status.
- Aksi konfirmasi, mulai perjalanan, selesai, batal.

### 7.10.4 Pembayaran

- Ringkasan status.
- Filter status dengan hitungan.
- Pencarian.
- Pratinjau bukti (zoom).
- Detail rekening/pesanan.
- Setujui/tolak dengan alasan.

### 7.10.5 Pengaturan

- Nama perusahaan, tagline, deskripsi.
- Kontak dan alamat.
- Warna aksen.
- Persentase DP.
- Rekening bank.
- Perubahan aksen langsung memengaruhi tema setelah disimpan.

## 7.11 Panel Web Filament

| Resource | Fitur |
| --- | --- |
| PO Bus | CRUD, foto, logo, video, fasilitas, tarif, status, field PO Bus |
| Tujuan | CRUD, biaya tambahan, status aktif |
| Pesanan | Daftar, detail, aksi konfirmasi/mulai/selesai/batal |
| Pembayaran | Daftar, pratinjau bukti, setujui/tolak |
| Pengaturan | Satu record pengaturan aplikasi |

Akses dibatasi untuk role `admin`. Pelanggan yang mencoba membuka panel akan ditolak.

## 7.12 Pengaturan Aplikasi

| Field | Efek |
| --- | --- |
| `company_name`, `tagline`, `description` | Brand di aplikasi dan invoice |
| `logo_path`, `hero_path` | Media brand |
| `whatsapp`, `instagram`, `address` | Kontak |
| `accent_color` | Warna aksen default |
| `dp_percentage` | Nominal DP |
| `bank_name`, `bank_account_number`, `bank_account_name` | Instruksi transfer |

## 7.13 API dan GraphQL

### 7.13.1 REST

- Prefix `/api`.
- Autentikasi Bearer JWT.
- Respons JSON konsisten.
- Dokumentasi di `/docs`, `/redoc`, `/openapi.json`.
- Alias `/api/docs`, `/api/redoc`, `/api/openapi.json`.

### 7.13.2 GraphQL

- Endpoint `/graphql` dan `/api/graphql`.
- GraphiQL tersedia di browser.
- Query: `settings`, `buses`, `bus`, `destinations`, `me`, `bookings`, `booking`, `bookingAvailability`, `adminDashboard`, `adminBookings`, `adminPayments`, `adminBuses`, `adminSettings`.
- Mutation: register, login, logout, createBooking, cancelBooking, createMidtransPayment, simulateMidtransPayment, adminConfirmBooking, adminStartTrip, adminCompleteBooking, adminCancelBooking, adminApprovePayment, adminRejectPayment, adminUpdateSettings, adminCreateBus, adminUpdateBus, adminDeleteBus.

### 7.13.3 Media

- File disajikan dari `/storage`.
- URL dibentuk dari host permintaan bila `PUBLIC_BASE_URL` belum diatur.
- CORS untuk pengembangan web.

## 7.14 Penanganan Kesalahan dan Kondisi Sistem

| Kondisi | Perilaku |
| --- | --- |
| Memuat data | Loading indicator/skeleton |
| Data kosong | Empty state dengan pesan |
| Pencarian kosong | Pesan “tidak ditemukan” dan reset filter |
| Timeout | Pesan koneksi dan tombol coba lagi |
| API mati | Status offline, alamat server dapat diubah |
| Database mati | API `503`, status database tidak terhubung |
| Validasi gagal | Pesan per field |
| Aksi ganda | Tombol dinonaktifkan saat proses |
| Midtrans gagal | Pesan dan opsi coba lagi/transfer manual |

# 8. Aturan Bisnis dan Validasi

| No. | Aturan | Penegakan |
| --- | --- | --- |
| BR-01 | Hanya PO Bus aktif yang tampil di katalog | API katalog |
| BR-02 | Seat Big Bus hanya 50/59; Medium Bus 30 | Pydantic + validasi admin |
| BR-03 | Unit tersedia = `unit_count` - pesanan beririsan | BookingService |
| BR-04 | Status pemblokir: pending, waiting_verification, confirmed, on_trip | BookingService |
| BR-05 | Tanggal mulai tidak boleh masa lalu | BookingService |
| BR-06 | Tanggal selesai tidak boleh sebelum mulai | BookingService |
| BR-07 | Total dihitung server | BookingService |
| BR-08 | DP mengikuti `app_settings.dp_percentage` | BookingService |
| BR-09 | Pelunasan hanya setelah DP disetujui | BookingService |
| BR-10 | DP tidak dapat dibayar dua kali | BookingService |
| BR-11 | Pembayaran manual maksimal 8 MB | Storage service |
| BR-12 | Video maksimal 50 MB | Storage service |
| BR-13 | Penolakan pembayaran wajib catatan | API admin |
| BR-14 | Pembayaran yang sudah diproses tidak dapat diproses ulang | API admin |
| BR-15 | Pembatalan mengikuti aturan status/DP | BookingService |
| BR-16 | Pelanggan hanya melihat pesanan miliknya | API booking |
| BR-17 | Admin hanya dapat diakses role admin | Security/Filament |
| BR-18 | Kode pesanan unik | BookingService |
| BR-19 | Invoice hanya untuk pembayaran disetujui | UI invoice |
| BR-20 | PO Bus dengan pesanan tidak dapat dihapus | API admin |

## 8.1 Tabel Transisi Status

| Dari | Ke | Pemicu | Syarat |
| --- | --- | --- | --- |
| — | `pending` | Buat pesanan | Unit tersedia |
| `pending` | `waiting_verification` | Unggah bukti | Tagihan valid |
| `waiting_verification` | `confirmed` | Setujui DP / konfirmasi admin | Pembayaran valid |
| `waiting_verification` | `pending` | Tolak pembayaran | Tidak ada pembayaran lain menunggu |
| `confirmed` | `on_trip` | Admin mulai perjalanan | Status confirmed |
| `on_trip` | `completed` | Admin selesai | Status on_trip |
| `pending` / `waiting_verification` | `cancelled` | Pelanggan/admin batal | Belum ada DP disetujui |

# 9. Model Data

## 9.1 Ringkasan Tabel

| Tabel | Fungsi | Field Kunci |
| --- | --- | --- |
| `users` | Akun dan peran | name, email, phone, role, is_active, avatar_path, google_id, password |
| `buses` | PO Bus | name, slug, category, capacity, unit_count, facilities, price_per_day, status, media, kontak, ketentuan |
| `bus_photos` | Galeri PO Bus | bus_id, path, is_primary, sort_order |
| `destinations` | Tujuan | name, slug, additional_price, is_active |
| `bookings` | Pesanan | code, user_id, bus_id, destination_id, dates, days, prices, dp, status |
| `payments` | Pembayaran | booking_id, type, amount, provider, proof_path, status, verifier |
| `booking_status_histories` | Audit status | booking_id, status, note, changed_by |
| `app_settings` | Pengaturan | company, tagline, accent_color, dp_percentage, bank |
| `personal_access_tokens` | Token Sanctum lama | tokenable, token, abilities |

## 9.2 Relasi

```
users 1 ─── N bookings
buses 1 ─── N bookings
buses 1 ─── N bus_photos
destinations 1 ─── N bookings
bookings 1 ─── N payments
bookings 1 ─── N booking_status_histories
users 1 ─── N payments (verified_by)
users 1 ─── N booking_status_histories (changed_by)
```

Detail field dan tipe data mengacu pada BRD v2.0 Bagian 9.

## 9.3 Integritas

- Foreign key dengan `CASCADE`, `RESTRICT`, atau `SET NULL` sesuai relasi.
- Indeks `(bus_id, start_date, end_date)` untuk ketersediaan.
- Indeks `(user_id, status)` untuk daftar pesanan.
- `provider_order_id` unik untuk Midtrans.

# 10. Arsitektur dan Tech Stack

## 10.1 Ringkasan Arsitektur

```
Flutter Client
   │  HTTPS JSON (REST) / GraphQL
   ▼
FastAPI ──────────────► MySQL 8.4
   │  SQLAlchemy/Alembic      ▲
   │                          │
   ├── /storage ◄─────────────┤
   │                          │
   ▼                          │
Midtrans (Snap/Webhook)       │
                              │
Laravel + Filament ───────────┘
   (panel admin web, API cadangan)
```

## 10.2 Tech Stack

| Lapisan | Teknologi |
| --- | --- |
| Klien | Flutter 3.50.2, Dart 3.14, Provider, `http`, `flutter_secure_storage`, `shared_preferences` |
| Media | `image_picker`, `file_picker`, `cached_network_image`, `video_player`, `fvp` |
| Pembayaran | `webview_flutter`, Midtrans Snap |
| Invoice | `pdf`, `printing` |
| Auth | `google_sign_in`, JWT |
| API | FastAPI, Pydantic, SQLAlchemy 2, Strawberry GraphQL, Alembic, PyJWT, pwdlib/Argon2 |
| Admin web | Laravel 13.45, Filament 3.3.61, Sanctum |
| Database | MySQL 8.4.5 |
| Deployment | Docker Compose, Adminer, skrip shell |
| Pengujian | `flutter test`, `pytest`, `php artisan test` |

# 11. Kebutuhan Non-Fungsional

## 11.1 Keamanan

- Argon2id untuk password baru; bcrypt lama tetap diverifikasi.
- JWT HS256 dengan `JWT_SECRET`; masa berlaku dapat dikonfigurasi.
- Token perangkat di `flutter_secure_storage`.
- Otorisasi admin di API dan Filament.
- Validasi unggahan dan pembatasan ukuran.
- Kredensial di `.env`; `.env.example` untuk dokumentasi.
- Webhook Midtrans diverifikasi signature.
- CORS dapat dikonfigurasi.

## 11.2 Kinerja

- Target respons endpoint < 500 ms pada lingkungan pengembangan.
- Gambar didekode sesuai ukuran tampil.
- Satu `LiquidGlassLayer` bersama untuk panel kaca.
- Animasi ambient dibatasi sekitar 10 fps.
- APK release arm64 sekitar 22,5 MB.
- R8, resource shrinker, dan obfuscation aktif.

## 11.3 Keandalan

- Timeout request dan startup.
- Health check `503` saat database mati.
- Migrasi idempoten.
- Fallback sync Midtrans.
- Mode simulasi.
- Pesan galat yang aman.

## 11.4 Usability

- Plus Jakarta Sans.
- Tema terang/gelap/sistem.
- Delapan aksen.
- Navigasi konsisten.
- Konfirmasi aksi destruktif.
- Responsif pada 430 px.

## 11.5 Kompatibilitas

- Android utama; USB dan emulator.
- Web dan Linux desktop.
- Struktur iOS tersedia.
- JDK 21 untuk build Android.

## 11.6 Maintainability

- Feature-first dan service layer.
- Router/schema/service/serializer di API.
- Migrasi Alembic/Laravel.
- Pengujian otomatis.
- Dokumentasi OpenAPI/GraphQL.

## 11.7 Integritas Data

- State machine terdokumentasi.
- Riwayat status.
- Validasi status pembayaran.
- Foreign key dan indeks.

## 11.8 Deployment

- FastAPI port 8000.
- Laravel port 80/8001.
- MySQL 3307.
- Adminer 8081.
- Docker Compose dan skrip.

# 12. Kriteria Penerimaan

## 12.1 Autentikasi

1. Pengguna dapat registrasi dengan data valid dan menerima token.
2. Pengguna dapat login dan diarahkan sesuai peran.
3. Login Google berhasil bila dikonfigurasi; bila tidak, pesan jelas.
4. Token tersimpan aman dan sesi pulih setelah aplikasi dibuka ulang.
5. Logout menghapus sesi.
6. Pelanggan tidak dapat mengakses endpoint admin.

## 12.2 Katalog

1. PO Bus aktif tampil di beranda dan katalog.
2. Pencarian dan filter kategori berfungsi.
3. Detail menampilkan foto, video, fasilitas, kontak, ketentuan, tarif.
4. Video autoplay/mute/loop atau fallback foto.
5. Empty/error state tampil.

## 12.3 Reservasi

1. Ketersediaan menampilkan unit dan status.
2. Booking ditolak saat unit habis.
3. Booking diterima saat unit tersedia.
4. Total, DP, dan sisa benar.
5. Kode pesanan unik.
6. Riwayat status awal tercatat.

## 12.4 Pembayaran Manual

1. Bukti DP dapat diunggah dan status menjadi menunggu verifikasi.
2. Admin dapat menyetujui dan pesanan menjadi confirmed.
3. Pelunasan hanya dapat dilakukan setelah DP disetujui.
4. Penolakan mengembalikan status sesuai aturan.
5. Bukti dapat dilihat admin.
6. Batas ukuran dan format divalidasi.

## 12.5 Midtrans

1. Transaksi Snap dapat dibuat.
2. Halaman Snap terbuka di WebView/browser.
3. Sync menandai pembayaran lunas.
4. Webhook memproses notifikasi valid.
5. Mode simulasi berfungsi tanpa server key.
6. Pembayaran manual dapat menggantikan transaksi online yang belum dibayar.

## 12.6 Invoice

1. Invoice tersedia setelah pembayaran disetujui.
2. Invoice memuat data yang benar.
3. Invoice dapat dipratinjau, dicetak, dan dibagikan.
4. Invoice tidak tersedia untuk pembayaran yang belum disetujui.

## 12.7 Riwayat dan Status

1. Daftar pesanan menampilkan data pengguna.
2. Filter semua/aktif/selesai berfungsi.
3. Timeline status tampil.
4. Pembatalan sesuai aturan.
5. Daftar menyegarkan setelah aksi.

## 12.8 Profil dan Tema

1. Avatar dapat diunggah/dihapus.
2. Tema terang/gelap/sistem berfungsi.
3. Delapan aksen berfungsi dan tersimpan.
4. Warna admin dapat dipulihkan.
5. Status server menampilkan API, database, Midtrans.
6. Alamat server dapat diubah.

## 12.9 Admin

1. Dasbor menampilkan statistik.
2. PO Bus CRUD dan media berfungsi.
3. PO Bus dengan pesanan tidak dapat dihapus.
4. Pesanan dapat dicari/filter/detail.
5. Status pesanan dapat diubah sesuai aturan.
6. Pembayaran dapat disetujui/ditolak.
7. Pengaturan tersimpan dan berdampak.
8. Panel Filament berfungsi.

## 12.10 API dan Database

1. REST dan GraphQL dapat diakses.
2. Dokumentasi tersedia.
3. JWT/Argon2 bekerja.
4. Endpoint admin menolak non-admin.
5. Ketersediaan menghitung unit.
6. Media dapat diakses.
7. Database menyimpan relasi dengan benar.

## 12.11 Penanganan Galat

1. Loading tampil saat memuat.
2. Empty state tampil.
3. Timeout menghasilkan pesan ramah.
4. API/database mati terdeteksi.
5. Validasi field tampil.
6. Aplikasi tidak force close.

# 13. Rencana dan Hasil Pengujian

## 13.1 Jenis Pengujian

| Jenis | Cakupan | Alat |
| --- | --- | --- |
| Unit/widget Flutter | Service, tema, invoice, halaman simulasi, navigasi | `flutter test` |
| Unit/integrasi API | REST, GraphQL, migrasi, Midtrans sync, importer video, dokumentasi | `pytest` |
| Feature Laravel | Auth, katalog, booking, admin, Filament, health | `php artisan test` |
| Analisis statis | Lint dan error Flutter | `flutter analyze` |
| Build | Web dan APK release | `flutter build` |
| E2E manual | Alur pelanggan dan admin | Chrome/emulator/perangkat |

## 13.2 Hasil Verifikasi

| Pemeriksaan | Hasil |
| --- | --- |
| `flutter test` | **36 test lulus** |
| `pytest` | **26 test lulus** |
| `php artisan test` | **45 test lulus / 243 assertion** |
| `flutter analyze` | 0 error / 0 warning (info deprecation lama) |
| `flutter build web` | Sukses |
| `flutter build apk --release` | Sukses, sekitar 22,5 MB, arm64-v8a |
| E2E pelanggan | Login → katalog → booking → pembayaran → invoice |
| E2E admin | Verifikasi pembayaran → status pesanan → pengaturan |

## 13.3 Skenario E2E Utama

### Pelanggan

1. Login dengan akun pelanggan.
2. Buka katalog, cari PO Bus, buka detail.
3. Pilih tanggal dan periksa ketersediaan.
4. Isi tujuan, titik jemput, catatan.
5. Buat pesanan.
6. Unggah bukti DP atau bayar Midtrans.
7. Tunggu verifikasi; lihat status berubah.
8. Unggah pelunasan setelah DP disetujui.
9. Buka invoice dan bagikan.
10. Lihat riwayat status.

### Admin

1. Login admin.
2. Lihat dasbor dan pembayaran tertunda.
3. Setujui DP.
4. Konfirmasi pesanan.
5. Mulai perjalanan.
6. Selesaikan pesanan.
7. Ubah pengaturan dan lihat efeknya.

## 13.4 Data Uji

| Akun | Kredensial | Peran |
| --- | --- | --- |
| Admin | `admin@myparwis.test` / `password` | Admin |
| Pelanggan | `rian@myparwis.test` / `password` | Customer |

Data PO Bus contoh: PHD Trans, MSM AFA Wisata, Qonita Wisata, Nagita Transport, Sinar Jaya Wisata, Barokah Trans.

# 14. Risiko dan Mitigasi

| Risiko | Dampak | Mitigasi |
| --- | --- | --- |
| API berubah tanpa dokumentasi | Klien rusak | OpenAPI, GraphQL schema, pengujian kontrak |
| Double-booking | Konflik operasional | Validasi unit, indeks, transaksi |
| Webhook Midtrans gagal | Status tidak sinkron | Endpoint sync, tombol muat ulang, simulasi |
| Konfigurasi Midtrans/Google kosong | Fitur online tidak aktif | Pesan jelas, mode simulasi |
| Bukti terlalu besar | Unggah gagal | Kompresi, batas 8 MB, validasi |
| Video besar | Performa buruk | Batas 50 MB, fallback foto, impor lokal |
| Database mati | Aplikasi error | Health check 503, pesan ramah, timeout |
| Perbedaan skema | Data tidak konsisten | Migrasi terkoordinasi, baseline, db-init |
| Kredensial bocor | Akses tidak sah | `.env`, `.gitignore`, review |
| Layar sempit | Overflow | Widget responsif, uji 430 px |
| Build Android gagal | Tidak dapat demo | JDK 21, arm64, dokumentasi |
| Waktu terbatas | Fitur tertunda | Prioritas MVP, backlog berstatus |

# 15. Lampiran

## Lampiran A. Daftar Endpoint REST

| Method | Endpoint | Auth | Keterangan |
| --- | --- | --- | --- |
| GET | `/api/health` | — | Status API/database |
| GET | `/api/settings` | — | Pengaturan publik |
| GET | `/api/buses` | — | Katalog |
| GET | `/api/buses/{id}` | — | Detail |
| GET | `/api/buses/{id}/availability` | — | Ketersediaan |
| GET | `/api/destinations` | — | Tujuan |
| POST | `/api/auth/register` | — | Registrasi |
| POST | `/api/auth/login` | — | Login |
| POST | `/api/auth/google` | — | Login Google |
| GET | `/api/users/me` | Bearer | Profil |
| POST | `/api/users/me/avatar` | Bearer | Unggah avatar |
| DELETE | `/api/users/me/avatar` | Bearer | Hapus avatar |
| POST | `/api/logout` | Bearer | Logout |
| GET | `/api/bookings` | Bearer | Pesanan pengguna |
| POST | `/api/bookings` | Bearer | Buat pesanan |
| GET | `/api/bookings/{code}` | Bearer | Detail pesanan |
| POST | `/api/bookings/{code}/cancel` | Bearer | Batal |
| POST | `/api/bookings/{code}/payments` | Bearer | Bukti manual |
| POST | `/api/bookings/{code}/payments/snap` | Bearer | Midtrans |
| POST | `/api/bookings/{code}/payments/{id}/simulate` | Bearer | Simulasi |
| POST | `/api/bookings/{code}/payments/{id}/sync` | Bearer | Sync |
| POST | `/api/payments/midtrans/notification` | — | Webhook |
| GET | `/api/admin/dashboard` | Admin | Statistik |
| GET | `/api/admin/bookings` | Admin | Pesanan |
| GET | `/api/admin/bookings/{code}` | Admin | Detail |
| POST | `/api/admin/bookings/{code}/confirm` | Admin | Konfirmasi |
| POST | `/api/admin/bookings/{code}/start-trip` | Admin | Mulai |
| POST | `/api/admin/bookings/{code}/complete` | Admin | Selesai |
| POST | `/api/admin/bookings/{code}/cancel` | Admin | Batal |
| GET | `/api/admin/payments` | Admin | Pembayaran |
| POST | `/api/admin/payments/{id}/approve` | Admin | Setujui |
| POST | `/api/admin/payments/{id}/reject` | Admin | Tolak |
| GET | `/api/admin/buses` | Admin | PO Bus |
| POST | `/api/admin/buses` | Admin | Tambah |
| PUT | `/api/admin/buses/{id}` | Admin | Ubah |
| DELETE | `/api/admin/buses/{id}` | Admin | Hapus |
| POST | `/api/admin/buses/{id}/photos` | Admin | Foto |
| DELETE | `/api/admin/buses/{id}/photos/{photo}` | Admin | Hapus foto |
| POST | `/api/admin/buses/{id}/photos/{photo}/primary` | Admin | Foto utama |
| POST | `/api/admin/buses/{id}/video` | Admin | Video |
| DELETE | `/api/admin/buses/{id}/video` | Admin | Hapus video |
| POST | `/api/admin/buses/{id}/logo` | Admin | Logo |
| DELETE | `/api/admin/buses/{id}/logo` | Admin | Hapus logo |
| GET | `/api/admin/settings` | Admin | Pengaturan |
| PUT | `/api/admin/settings` | Admin | Simpan |

## Lampiran B. Label Status

| Status pesanan | Label UI |
| --- | --- |
| `pending` | Pending |
| `waiting_verification` | Menunggu Verifikasi |
| `confirmed` | Dikonfirmasi |
| `on_trip` | Berjalan |
| `completed` | Selesai |
| `cancelled` | Dibatalkan |

| Status pembayaran | Label UI |
| --- | --- |
| `unverified` | Menunggu Verifikasi |
| `approved` | Disetujui |
| `rejected` | Ditolak |

## Lampiran C. Preset Aksen

| Nama | Nilai |
| --- | --- |
| Violet | `#7C3AED` |
| Biru | `#2563EB` |
| Sian | `#0891B2` |
| Hijau | `#16A34A` |
| Amber | `#D97706` |
| Oranye | `#EA580C` |
| Merah | `#DC2626` |
| Pink | `#DB2777` |

## Lampiran D. Variabel Lingkungan Utama

| Variabel | Fungsi |
| --- | --- |
| `DATABASE_URL` | Koneksi MySQL |
| `JWT_SECRET` | Kunci JWT |
| `JWT_ACCESS_TOKEN_MINUTES` | Masa berlaku token |
| `GOOGLE_CLIENT_IDS` | Client ID Google yang diizinkan |
| `MIDTRANS_SERVER_KEY` | Kunci server Midtrans |
| `MIDTRANS_CLIENT_KEY` | Kunci klien Midtrans |
| `MIDTRANS_IS_PRODUCTION` | Mode produksi/sandbox |
| `PUBLIC_BASE_URL` | Basis URL media |
| `CORS_ORIGINS` | Origin yang diizinkan |
| `MAX_UPLOAD_BYTES` | Batas unggah gambar |
| `MAX_VIDEO_BYTES` | Batas unggah video |
| `STORAGE_ROOT` | Lokasi penyimpanan media |

## Lampiran E. Catatan Pengembangan Lanjutan

1. Tambahkan push notification untuk perubahan status dan pengingat pelunasan.
2. Tambahkan alur refund dan pembatalan otomatis.
3. Tambahkan laporan ekspor pendapatan/operasional.
4. Evaluasi multi-bahasa dan multi-mata uang.
5. Tambahkan ulasan/rating dengan moderasi.
6. Tambahkan pemantauan performa dan log audit.
7. Finalisasi rubrik penilaian dan umpan balik dosen.
