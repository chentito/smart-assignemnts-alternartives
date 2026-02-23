#!/usr/bin/env bash
set -euo pipefail

DATADIR="/var/lib/mysql"
SOCKET="/var/run/mysqld/mysqld.sock"
KEYRING_DIR="/var/lib/mysql-keyring"

if [[ "${1:0:1}" = '-' ]]; then
  set -- mysqld "$@"
fi

if [[ "$1" != "mysqld" ]]; then
  exec "$@"
fi

mkdir -p "$DATADIR" /var/run/mysqld "$KEYRING_DIR"
chown -R mysql:mysql "$DATADIR" /var/run/mysqld "$KEYRING_DIR"

MYSQL_ROOT_PASSWORD="${MYSQL_ROOT_PASSWORD:-root}"
MYSQL_DATABASE="${MYSQL_DATABASE:-smart_assignments}"
MYSQL_USER="${MYSQL_USER:-app_user}"
MYSQL_PASSWORD="${MYSQL_PASSWORD:-app_password}"

if [[ ! -d "$DATADIR/mysql" ]]; then
  echo "Initializing MySQL data directory..."
  mysqld --defaults-file=/etc/mysql/my.cnf --initialize-insecure --user=mysql

  echo "Starting temporary MySQL server..."
  mysqld --defaults-file=/etc/mysql/my.cnf --user=mysql --skip-networking --socket="$SOCKET" &

  for i in {60..0}; do
    if mysqladmin --socket="$SOCKET" ping &>/dev/null; then
      break
    fi
    sleep 1
  done

  if ! mysqladmin --socket="$SOCKET" ping &>/dev/null; then
    echo "MySQL temporary startup failed"
    exit 1
  fi

  mysql --socket="$SOCKET" -uroot <<EOSQL
ALTER USER 'root'@'localhost' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
CREATE USER IF NOT EXISTS 'root'@'%' IDENTIFIED BY '${MYSQL_ROOT_PASSWORD}';
GRANT ALL PRIVILEGES ON *.* TO 'root'@'%' WITH GRANT OPTION;
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${MYSQL_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
FLUSH PRIVILEGES;
EOSQL

  for file in /docker-entrypoint-initdb.d/*; do
    case "$file" in
      *.sql)
        echo "Running SQL script: $file"
        mysql --socket="$SOCKET" -uroot -p"${MYSQL_ROOT_PASSWORD}" "${MYSQL_DATABASE}" < "$file"
        ;;
      *.sh)
        echo "Running shell script: $file"
        bash "$file"
        ;;
      *)
        echo "Skipping file: $file"
        ;;
    esac
  done

  mysqladmin --socket="$SOCKET" -uroot -p"${MYSQL_ROOT_PASSWORD}" shutdown
  echo "MySQL initialization finished"
fi

exec "$@"
