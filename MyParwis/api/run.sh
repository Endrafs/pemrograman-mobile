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

if [ "$RELOAD" = "1" ]; then
  exec python3 -m uvicorn app.main:app --host "$HOST" --port "$PORT" --reload
fi

exec python3 -m uvicorn app.main:app --host "$HOST" --port "$PORT"
