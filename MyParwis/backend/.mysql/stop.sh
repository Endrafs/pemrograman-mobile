#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MYSQL_HOME="$ROOT/.mysql/mysql-8.4.5-linux-glibc2.28-x86_64"
export LD_LIBRARY_PATH="$ROOT/.mysql/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
"$MYSQL_HOME/bin/mysqladmin" --defaults-file="$ROOT/.mysql/my.cnf" -uroot shutdown || true
echo "MySQL stopped"
