# Tahap 2 — Booking & Pembayaran

Dokumen ini merangkum lingkup, keputusan teknis, dan hasil verifikasi Tahap 2. Tahap 2 mengaktifkan alur inti MyParwis: pelanggan membuat pesanan, memilih tanggal dan tujuan, membayar DP, lalu melunasi; admin memverifikasi bukti transfer dan mengelola status perjalanan.

## 1. Lingkup yang diselesaikan

### Backend (Laravel)

- `BookingService` sebagai satu-satunya sumber logika bisnis:
  - Pengecekan ketersediaan armada pada rentang tanggal (status aktif: `pending`, `waiting_verification`, `confirmed`, `on_trip`).
  - Pembuatan pesanan dengan kode unik `MPW-YYMMDD-XXXX`.
  - Perhitungan `days`, `total_price`, `dp_amount`, dan `remaining_amount` sepenuhnya di server.
  - Registrasi bukti pembayaran (`dp` / `settlement`).
  - Persetujuan dan penolakan pembayaran oleh admin.
  - Pembatalan pesanan beserta pencatatan riwayat status.
- Endpoint API baru:
  - `GET /api/buses/{bus}/availability`
  - `GET /api/bookings`, `POST /api/bookings`
  - `GET /api/bookings/{code}`
  - `POST /api/bookings/{code}/cancel`
  - `POST /api/bookings/{code}/payments` (multipart unggah bukti)
- Validasi request terpisah di `app/Http/Requests/Api/`.
- `BookingResource` dan `PaymentResource` dengan label Rupiah siap pakai, instruksi bank, `next_payment_type`, `paid_amount`, `is_fully_paid`, dan `can_be_cancelled`.
- Panel admin Filament:
  - **Pesanan**: daftar + halaman lihat, aksi `Konfirmasi`, `Mulai Perjalanan`, `Selesaikan`, dan `Batalkan`.
  - **Pembayaran**: daftar dengan pratinjau bukti, aksi `Setujui` / `Tolak` beserta konfirmasi, dan modal detail.
- 9 test fitur booking (total 19 test backend) mencakup ketersediaan, perhitungan DP, konflik jadwal, unggah bukti, kepemilikan pesanan, verifikasi admin, pembatalan, dan larangan batal setelah DP disetujui.

### Flutter

- Model baru: `Booking`, `BookingPayment`, `BookingBus`, `BookingDestination`, `BookingStatusEntry`, `PaymentInstructions`, dan `BusAvailability`.
- `BookingService` untuk ketersediaan, daftar, detail, pembuatan, unggah bukti (multipart), dan pembatalan.
- `ApiClient.postMultipart` untuk unggah berkas dengan header Bearer.
- `AppState.bookingService` + `bookingChanges` (`ValueNotifier`) agar daftar pesanan menyegarkan diri setelah aksi.
- **Form pesanan** (`BookingFormPage`):
  - Pemilih rentang tanggal, dropdown tujuan opsional, titik jemput, catatan.
  - Ringkasan biaya langsung: tarif × hari, biaya tujuan, total, DP, sisa pelunasan.
  - Pengecekan ketersediaan otomatis setelah tanggal dipilih.
- **Detail pesanan** (`BookingDetailPage`):
  - Kartu status, ringkasan perjalanan, rincian biaya, instruksi pembayaran + salin nomor rekening.
  - Riwayat pembayaran dengan pratinjau bukti, timeline status, dan tombol batal bila diizinkan.
  - Bilah unggah bukti kontekstual (`DP` atau `Pelunasan`) dengan sheet konfirmasi dan catatan.
- **Riwayat pesanan** (`BookingsPage`): filter Semua/Aktif/Selesai, petunjuk pembayaran menunggu verifikasi, pull-to-refresh, dan penyegaran otomatis.
- Tombol **Pesan Sekarang** pada detail armada kini membuka form pesanan.

## 2. Keputusan teknis

| Topik | Keputusan |
| --- | --- |
| Sumber nominal | Server menghitung DP/pelunasan; nominal dari klien tidak dipercaya |
| Status pesanan | `pending → waiting_verification → confirmed → on_trip → completed`, plus `cancelled` |
| Verifikasi DP | Persetujuan DP mengubah pesanan menjadi `confirmed` |
| Verifikasi pelunasan | Persetujuan pelunasan mempertahankan `confirmed`; pesanan menjadi lunas |
| Penolakan pembayaran | Bila tidak ada pembayaran `unverified` lain, pesanan kembali ke `pending` |
| Pembatalan | Hanya saat `pending`, atau `waiting_verification` yang belum punya DP disetujui |
| Kode pesanan | `MPW-YYMMDD-XXXX`, unik per hari |
| Bukti transfer | Disimpan di disk `public` (`storage/app/public/payments/...`) |
| URL file | `asset('storage/'.$path)` agar dapat diakses dari emulator Android |
| Sinkronisasi UI | `ValueNotifier` `bookingChanges`, tanpa polling |

## 3. Alur end-to-end

### Pelanggan

1. Buka detail armada → **Pesan Sekarang**.
2. Pilih rentang tanggal; aplikasi memeriksa ketersediaan.
3. Pilih tujuan (opsional), isi titik jemput dan catatan.
4. **Buat Pesanan** → halaman detail menampilkan instruksi transfer DP.
5. Transfer DP, lalu **Unggah Bukti DP**.
6. Setelah admin menyetujui, pesanan berstatus `confirmed` dan tagihan berikutnya adalah pelunasan.
7. Unggah bukti pelunasan; setelah disetujui, pesanan lunas.

### Admin

1. Login ke `/admin` → menu **Pembayaran**.
2. Buka aksi **Setujui** / **Tolak** pada bukti yang masuk.
3. Menu **Pesanan** untuk melihat detail dan menjalankan aksi status:
   `Konfirmasi` → `Mulai Perjalanan` → `Selesaikan`, atau `Batalkan`.

## 4. Ringkasan API

| Method | Endpoint | Keterangan |
| --- | --- | --- |
| GET | `/api/buses/{bus}/availability?start_date=&end_date=` | Ketersediaan armada |
| GET | `/api/bookings?status=` | Daftar pesanan milik pengguna |
| POST | `/api/bookings` | Buat pesanan (`bus_id`, tanggal, titik jemput, tujuan, catatan) |
| GET | `/api/bookings/{code}` | Detail pesanan |
| POST | `/api/bookings/{code}/cancel` | Batalkan pesanan |
| POST | `/api/bookings/{code}/payments` | Unggah bukti (`type`, `proof`, `note`) |

Semua endpoint pesanan memerlukan token Sanctum. Pesanan milik pengguna lain mengembalikan `403`.

## 5. Verifikasi

| Pemeriksaan | Hasil |
| --- | --- |
| `php artisan test` | 19 test, 70 assertion lulus |
| `flutter analyze` | Tidak ada issue |
| `flutter test` | 2 test lulus |
| `flutter build web --release` | Berhasil |
| E2E pelanggan: login → buat pesanan → unggah DP → unggah pelunasan | Berhasil |
| E2E admin: setujui DP → status `confirmed` → setujui pelunasan → lunas, batal terkunci | Berhasil |

Data demo hasil E2E:

- `MPW-261130-IIIW` — Rangers, 19–20 Des 2026, `confirmed`, lunas (DP + pelunasan disetujui).
- `MPW-261130-LYX9` — Rangers, 22–24 Des 2026, `waiting_verification`, bukti DP menunggu verifikasi.

Tangkapan layar tahap ini:

| Aplikasi | Panel admin |
| --- | --- |
| ![Daftar pesanan](screenshots/app-bookings.png) | ![Daftar pesanan admin](screenshots/admin-bookings.png) |
| ![Form pesanan](screenshots/app-booking-form.png) | ![Detail pesanan admin](screenshots/admin-booking-detail.png) |
| ![Pemilih tanggal](screenshots/app-booking-date-picker.png) | ![Daftar pembayaran](screenshots/admin-payments.png) |
| ![Menunggu verifikasi](screenshots/app-booking-waiting.png) | ![Verifikasi pembayaran](screenshots/admin-payment-verify.png) |
| ![Pesanan lunas](screenshots/app-booking-confirmed.png) | |

## 6. Batasan yang diketahui

- Belum ada emulator Android; UI diverifikasi di Chrome pada viewport 430×932. Build APK menunggu lisensi Android SDK.
- Belum ada notifikasi push/WhatsApp otomatis saat status berubah.
- Belum ada pembatalan oleh admin dengan alasan/alur refund; pembatalan hanya mengubah status.
- Belum ada unggah ulang otomatis setelah bukti ditolak; pelanggan membuat unggahan baru.
- Belum ada statistik dasbor (pendapatan, pesanan aktif) dan laporan ekspor.
- Reset password dan edit profil belum tersedia.

## 7. Langkah berikutnya (Tahap 3)

1. Notifikasi status pesanan (in-app/push) dan pengingat pelunasan.
2. Dasbor admin dengan ringkasan pendapatan, pesanan aktif, dan pembayaran menunggu verifikasi.
3. Edit profil, ubah kata sandi, dan reset password.
4. Polish rilis: ikon aplikasi, splash native, build APK bertanda tangan, dan dokumentasi akhir.
