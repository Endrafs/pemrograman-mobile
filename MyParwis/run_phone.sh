#!/usr/bin/env bash
# Jalankan MyParwis di HP fisik.
#
# - Bila ada perangkat ADB (USB), skrip memakai `adb reverse` sehingga aplikasi
#   cukup mengakses http://127.0.0.1:8000/api dari dalam HP.
# - Bila tidak ada kabel USB, skrip memakai IP LAN komputer dan HP harus berada
#   di Wi-Fi yang sama.
set -euo pipefail
cd "$(dirname "$0")"

API_URL=""
ADB_DEVICE="$(adb devices 2>/dev/null | awk 'NR > 1 && $2 == "device" { print $1; exit }')"

if [ -n "${ADB_DEVICE}" ]; then
  if adb -s "${ADB_DEVICE}" reverse tcp:8000 tcp:8000 >/dev/null 2>&1; then
    API_URL="http://127.0.0.1:8000/api"
    echo "Mode USB (adb reverse) untuk perangkat ${ADB_DEVICE}."
  fi
fi

if [ -z "${API_URL}" ]; then
  LAN_IP="$(hostname -I 2>/dev/null | awk '{print $1}')"
  if [ -z "${LAN_IP}" ]; then
    LAN_IP="$(ip route get 1.1.1.1 2>/dev/null | awk '{for (i = 1; i <= NF; i++) if ($i == "src") { print $(i + 1); exit }}')"
  fi

  if [ -z "${LAN_IP}" ]; then
    echo "Tidak dapat mendeteksi IP LAN komputer." >&2
    echo "Jalankan manual: flutter run --dart-define=API_BASE_URL=http://<IP-komputer>:8000/api" >&2
    exit 1
  fi

  API_URL="http://${LAN_IP}:8000/api"
  echo "Mode Wi-Fi: pastikan HP berada di Wi-Fi yang sama dengan komputer."
fi

echo "MyParwis akan memakai API: ${API_URL}"
echo "Pastikan backend (backend/dev.sh) sudah berjalan."
echo

exec flutter run --dart-define=API_BASE_URL="${API_URL}" "$@"
