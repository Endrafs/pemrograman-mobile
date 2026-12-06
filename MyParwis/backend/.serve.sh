#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"
export PATH="$ROOT/.bin:$PATH"
setsid php artisan serve --host=127.0.0.1 --port=8000 > "$ROOT/.server.log" 2>&1 < /dev/null &
sleep 2
curl -s -o /dev/null -w 'API http://127.0.0.1:8000/api/settings -> %{http_code}\n' http://127.0.0.1:8000/api/settings
