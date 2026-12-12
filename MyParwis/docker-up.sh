#!/usr/bin/env bash
# Menyalakan seluruh stack Docker MyParwis dengan pemeriksaan awal.
#
# Pemakaian:
#   bash docker-up.sh
#
# Script ini:
#   1. memastikan Docker Desktop/engine berjalan;
#   2. menyalakan MySQL portable di host (port 3307) bila belum hidup;
#   3. mendeteksi bentrok port 8000/8081 dengan proses non-Docker
#      (misalnya API yang dijalankan langsung lewat `bash api/run.sh`);
#   4. menjalankan `docker compose up -d --build`;
#   5. menunggu API benar-benar sehat sebelum selesai.
set -euo pipefail

cd "$(dirname "$0")"

port_in_use() {
  # `ss -ltn` tidak butuh akses proses, jadi tetap bekerja untuk port yang
  # diproksikan Docker Desktop.
  ss -ltn "sport = :$1" 2>/dev/null | grep -q LISTEN
}

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker tidak ditemukan. Pasang Docker Desktop lalu aktifkan integrasi WSL 2." >&2
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  echo "Docker Desktop/engine belum berjalan. Buka Docker Desktop lalu jalankan ulang script ini." >&2
  exit 1
fi

# MySQL portable adalah database bersama Laravel/Filament/FastAPI. Container
# API mengaksesnya lewat host.docker.internal:3307.
if port_in_use 3307; then
  echo "MySQL portable sudah berjalan di port 3307."
else
  echo "Menyalakan MySQL portable di port 3307..."
  bash backend/.mysql/start.sh
fi

# Bila port sudah dipakai tetapi container layanan terkait belum jalan, berarti
# ada proses lain (paling sering API host `bash api/run.sh`) yang menghalangi.
check_port() {
  local port="$1" service="$2" label="$3"
  local running
  running="$(docker compose ps -q --status running "$service" 2>/dev/null || true)"
  if port_in_use "$port" && [ -z "$running" ]; then
    echo "Port $port (${label}) sudah dipakai proses lain." >&2
    echo "Hentikan proses tersebut lebih dulu, misalnya API yang dijalankan langsung:" >&2
    echo "  fuser -k ${port}/tcp" >&2
    echo "Setelah itu jalankan lagi: bash docker-up.sh" >&2
    exit 1
  fi
}

check_port 8000 api "FastAPI"
check_port 8081 adminer "Adminer"

echo "Menjalankan container (build bila kode berubah)..."
docker compose up -d --build --remove-orphans

echo "Menunggu API sehat di http://127.0.0.1:8000 ..."
status="000"
for _ in $(seq 1 60); do
  status="$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8000/api/health || true)"
  if [ "$status" = "200" ]; then
    break
  fi
  sleep 1
done

docker compose ps

if [ "$status" != "200" ]; then
  echo "API belum sehat (HTTP $status). Log terakhir:" >&2
  docker compose logs --tail=60 api >&2 || true
  exit 1
fi

echo
echo "Siap:"
echo "  API      : http://127.0.0.1:8000/api/health"
echo "  Dokumen  : http://127.0.0.1:8000/docs"
echo "  Adminer  : http://127.0.0.1:8081"
echo "Catatan: container db-init memang berhenti setelah membuat skema (exit 0)."
