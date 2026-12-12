#!/usr/bin/env bash
# Jalankan Filament di http://MyParwis/admin.
#
# Skrip ini menambahkan alias host `MyParwis` ke /etc/hosts (sekali) lalu
# menyalakan Laravel di port 80. Port 80 memerlukan sudo, jadi Anda akan
# diminta password satu kali. MySQL tetap berjalan sebagai pengguna biasa.
#
# Pemakaian:
#   bash backend/admin.sh
#
# Catatan Windows: tambahkan baris berikut ke
#   C:\Windows\System32\drivers\etc\hosts
#   127.0.0.1 MyParwis
# lalu akses http://MyParwis/admin dari browser Windows.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ALIAS="MyParwis"

if ! getent hosts "$ALIAS" >/dev/null 2>&1; then
  echo "[i] Menambahkan alias host 127.0.0.1 $ALIAS ke /etc/hosts (perlu sudo)..."
  printf '127.0.0.1\t%s\n' "$ALIAS" | sudo tee -a /etc/hosts >/dev/null
fi

echo ""
echo "  Panel admin Filament: http://$ALIAS/admin"
echo "  Login: admin@myparwis.test / password"
echo ""

cd "$ROOT"
exec env PORT=80 HOST=0.0.0.0 bash "$ROOT/dev.sh"
