#!/usr/bin/env bash
# Satu perintah untuk menjalankan seluruh backend MyParwis:
#   - memastikan ekstensi PHP pdo_mysql tersedia
#   - menyalakan MySQL portable (port 3307)
#   - membersihkan cache config/route
#   - menyalakan Laravel API di 0.0.0.0:8000
#
# Pemakaian:
#   bash dev.sh              # host 0.0.0.0, port 8000
#   PORT=8001 bash dev.sh    # ganti port
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

PHP_BIN="${PHP_BIN:-php}"

# 1. Pastikan driver MySQL tersedia. Jika PHP sistem tidak punya pdo_mysql,
#    gunakan wrapper lokal .bin/php (bila ekstensinya tersedia).
if ! "$PHP_BIN" -r 'exit(in_array("mysql", PDO::getAvailableDrivers(), true) ? 0 : 1);' >/dev/null 2>&1; then
  if [ -x "$ROOT/.bin/php" ] && "$ROOT/.bin/php" -r 'exit(in_array("mysql", PDO::getAvailableDrivers(), true) ? 0 : 1);' >/dev/null 2>&1; then
    PHP_BIN="$ROOT/.bin/php"
    echo "[i] PHP sistem tidak punya pdo_mysql; memakai wrapper lokal .bin/php"
  else
    echo "[x] Ekstensi PHP pdo_mysql belum terpasang." >&2
    echo "    Jalankan: sudo apt-get install -y php8.3-mysql" >&2
    echo "    lalu ulangi: bash dev.sh" >&2
    exit 1
  fi
fi

# 2. Nyalakan MySQL portable (idempotent: aman dijalankan berulang).
if ! bash "$ROOT/.mysql/start.sh"; then
  echo "[x] MySQL gagal dinyalakan. Lihat backend/.mysql/run/mysqld.err" >&2
  exit 1
fi

# 3. Bersihkan cache agar perubahan .env / route langsung terbaca.
"$PHP_BIN" artisan config:clear >/dev/null 2>&1 || true
"$PHP_BIN" artisan route:clear >/dev/null 2>&1 || true

# 4. Pastikan Laravel benar-benar bisa konek ke database.
if ! "$PHP_BIN" -r '
require "vendor/autoload.php";
$app = require "bootstrap/app.php";
$app->make(Illuminate\Contracts\Console\Kernel::class)->bootstrap();
Illuminate\Support\Facades\DB::connection()->getPdo();
' >/dev/null 2>&1; then
  echo "[x] Laravel tidak bisa terhubung ke MySQL memakai konfigurasi backend/.env" >&2
  echo "    Cek DB_HOST, DB_PORT, DB_DATABASE, DB_USERNAME, DB_PASSWORD di backend/.env" >&2
  exit 1
fi

PORT="${PORT:-8000}"
HOST="${HOST:-0.0.0.0}"

# Port < 1024 (mis. 80 untuk http://MyParwis/admin) memerlukan hak root.
# Hanya proses web server yang dinaikkan haknya; MySQL tetap berjalan sebagai
# pengguna biasa agar berkas data tidak menjadi milik root.
PHP_RUN=()
if [ "$PORT" -lt 1024 ] && [ "$(id -u)" -ne 0 ]; then
  if ! command -v sudo >/dev/null 2>&1; then
    echo "[x] Port $PORT memerlukan sudo, tetapi sudo tidak tersedia." >&2
    echo "    Gunakan PORT=8001 bash dev.sh atau jalankan backend/admin.sh." >&2
    exit 1
  fi

  if [[ "$PHP_BIN" != /* ]]; then
    PHP_BIN="$(command -v "$PHP_BIN" || printf '%s' "$PHP_BIN")"
  fi

  PHP_RUN=(sudo -E env "PATH=$PATH")
  echo "[i] Port $PORT memerlukan sudo untuk menyalakan web server."
fi

# 5. Hentikan listener lama di port yang sama (hanya proses PHP) supaya tidak
#    bentrok saat server dijalankan ulang.
if command -v ss >/dev/null 2>&1 && ss -Htln "sport = :$PORT" 2>/dev/null | grep -q .; then
  OLD_PID="$(ss -Htlnp "sport = :$PORT" 2>/dev/null | grep -oE 'pid=[0-9]+' | head -1 | cut -d= -f2 || true)"
  if [ -n "${OLD_PID:-}" ] && grep -qi php "/proc/$OLD_PID/comm" 2>/dev/null; then
    echo "[i] Menghentikan server PHP lama (pid $OLD_PID) di port $PORT..."
    kill "$OLD_PID" 2>/dev/null || true
    sleep 1
  else
    echo "[x] Port $PORT sudah dipakai proses lain. Hentikan dulu atau pakai PORT=8001 bash dev.sh" >&2
    exit 1
  fi
fi

echo ""
echo "  MyParwis API siap:"
echo "  - Web / Linux desktop : http://127.0.0.1:$PORT/api"
echo "  - Android emulator    : http://10.0.2.2:$PORT/api"
echo "  - HP fisik (satu WiFi): http://<IP-komputer>:$PORT/api"
echo "  - Cek kesehatan       : http://127.0.0.1:$PORT/api/health"
if [ "$PORT" -eq 80 ]; then
  echo "  - Panel admin         : http://MyParwis/admin"
fi
echo ""
echo "  Tekan Ctrl+C untuk menghentikan server."
echo ""

# 6. Naikkan batas upload agar foto dari HP (3-8 MB) dan video PO Bus
#    (MP4/WebM maks. 50 MB) tidak gagal di tengah jalan. Nilai ini hanya
#    berlaku untuk server pengembangan ini.
#
#    `artisan serve` menjalankan proses `php -S` baru sehingga opsi -d milik
#    proses induk tidak ikut terbawa. Menjalankan server bawaan PHP secara
#    langsung memastikan batas upload benar-benar dipakai, sekaligus tetap
#    memakai server.php untuk header CORS aset /storage.
cd "$ROOT/public"
exec "${PHP_RUN[@]}" "$PHP_BIN" \
  -d upload_max_filesize=52M \
  -d post_max_size=56M \
  -d memory_limit=256M \
  -S "$HOST:$PORT" "$ROOT/server.php"
