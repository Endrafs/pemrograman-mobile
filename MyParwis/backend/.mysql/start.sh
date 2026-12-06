#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MYSQL_HOME="$ROOT/.mysql/mysql-8.4.5-linux-glibc2.28-x86_64"
export LD_LIBRARY_PATH="$ROOT/.mysql/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
mkdir -p "$ROOT/.mysql/run"

# Generate a portable config on first run (or if the checkout moved).
if [ ! -f "$ROOT/.mysql/my.cnf" ]; then
  cat > "$ROOT/.mysql/my.cnf" <<CNF
[mysqld]
basedir=$MYSQL_HOME
datadir=$ROOT/.mysql/data
port=3307
bind-address=127.0.0.1
socket=$ROOT/.mysql/run/mysql.sock
pid-file=$ROOT/.mysql/run/mysqld.pid
log-error=$ROOT/.mysql/run/mysqld.err
mysqlx=0
skip-name-resolve
character-set-server=utf8mb4
collation-server=utf8mb4_unicode_ci

[client]
port=3307
socket=$ROOT/.mysql/run/mysql.sock
host=127.0.0.1
user=root
CNF
fi

if [ -f "$ROOT/.mysql/run/mysqld.pid" ] && kill -0 "$(cat "$ROOT/.mysql/run/mysqld.pid")" 2>/dev/null; then
  echo "MySQL already running (pid $(cat "$ROOT/.mysql/run/mysqld.pid"))"
  exit 0
fi

setsid "$MYSQL_HOME/bin/mysqld" --defaults-file="$ROOT/.mysql/my.cnf" >/dev/null 2>&1 < /dev/null &

for _ in $(seq 1 60); do
  if "$MYSQL_HOME/bin/mysqladmin" --defaults-file="$ROOT/.mysql/my.cnf" -uroot ping >/dev/null 2>&1; then
    echo "MySQL is up on 127.0.0.1:3307"
    exit 0
  fi
  sleep 1
done

echo "MySQL failed to start" >&2
tail -30 "$ROOT/.mysql/run/mysqld.err" >&2
exit 1
