#!/usr/bin/env bash
# Menjalankan REST API + GraphQL MyParwis dengan FastAPI.
#
# Pemakaian:
#   bash api/run.sh                 # port 8000
#   PORT=8001 bash api/run.sh       # port lain
#   RELOAD=0 bash api/run.sh        # tanpa auto-reload (produksi)
set -euo pipefail

cd "$(dirname "$0")"

PORT="${PORT:-8000}"
HOST="${HOST:-0.0.0.0}"
RELOAD="${RELOAD:-1}"

if [ ! -f "../backend/.env" ]; then
  echo "Peringatan: backend/.env tidak ditemukan. Nilai bawaan akan dipakai." >&2
fi

# Terapkan migrasi Alembic (pertemuan 9). Bila database belum siap, API tetap
# dinyalakan dan migrasi bisa dijalankan ulang dengan `python -m app.migrate`.
if ! python3 -m app.migrate; then
  echo "Peringatan: migrasi database belum bisa dijalankan (database siap?)." >&2
fi

# Cegah bentrok dengan container Docker yang memakai port yang sama. Tanpa
# pemeriksaan ini uvicorn gagal dengan pesan "address already in use" yang
# membingungkan, sementara Docker juga tidak bisa memetakan port 8000.
if command -v ss >/dev/null 2>&1 && ss -ltn "sport = :$PORT" 2>/dev/null | grep -q LISTEN; then
  echo "Port $PORT sudah dipakai. Jika container Docker MyParwis sedang berjalan," >&2
  echo "gunakan 'docker compose up -d' atau hentikan container dulu:" >&2
  echo "  docker compose stop api" >&2
  echo "Jika ada proses lain, hentikan dengan: fuser -k ${PORT}/tcp" >&2
  exit 1
fi

if [ "$RELOAD" = "1" ]; then
  exec python3 -m uvicorn app.main:app --host "$HOST" --port "$PORT" --reload
fi

exec python3 -m uvicorn app.main:app --host "$HOST" --port "$PORT"
