#!/bin/bash
set -e

export MARIADB_ROOT_PW=$(cat /run/secrets/mariadb_root_password)
export MARIADB_USER_PW=$(cat /run/secrets/mariadb_user_password)

echo "[MariaDB] Initializing..."

mkdir -p /var/run/mysqld /var/lib/mysql
chown -R mysql:mysql /var/run/mysqld /var/lib/mysql
chmod 755 /var/run/mysqld /var/lib/mysql

if [ ! -d "/var/lib/mysql/mysql" ]; then
    echo "[MariaDB] First start: initializing database..."
    mysql_install_db --user=mysql --datadir=/var/lib/mysql --skip-test-db
fi

echo "[MariaDB] Creating database='${MARIADB_DATABASE}' user='${MARIADB_USER}'"
cat > /tmp/init.sql << EOF
SET PASSWORD FOR 'root'@'localhost' = PASSWORD('${MARIADB_ROOT_PW}');
CREATE DATABASE IF NOT EXISTS \`${MARIADB_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MARIADB_USER}'@'%' IDENTIFIED BY '${MARIADB_USER_PW}';
GRANT ALL PRIVILEGES ON \`${MARIADB_DATABASE}\`.* TO '${MARIADB_USER}'@'%';
FLUSH PRIVILEGES;
EOF

echo "[MariaDB] Starting MariaDB..."
exec mysqld --user=mysql --bind-address=0.0.0.0 --port=${MARIADB_PORT} --init-file=/tmp/init.sql
