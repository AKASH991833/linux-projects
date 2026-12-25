#!/usr/bin/env bash
# Only run on a disposable GitHub-hosted Linux runner.
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && ${RUNNER_ENVIRONMENT:-} == github-hosted ]] || exit 2
cd "$(dirname "$0")/.."
db=$(docker run -d --network none -e MARIADB_ROOT_PASSWORD="$(openssl rand -hex 24)" \
  -v "$PWD/23-Database-Replication/db-backup.sh:/demo.sh:ro" mariadb:11.4)
trap 'docker rm -f "$db" >/dev/null' EXIT
for _ in {1..60}; do
  if docker exec "$db" healthcheck.sh --connect --innodb_initialized >/dev/null 2>&1; then break; fi
  sleep 2
done
docker exec -i "$db" bash -seu <<'SQLTEST'
export MYSQL_PWD="$MARIADB_ROOT_PASSWORD"
export DB_BACKUP_DIR=/tmp/dumps
mariadb -e 'CREATE DATABASE shopdb; CREATE TABLE shopdb.orders(id INT PRIMARY KEY); INSERT INTO shopdb.orders VALUES (42)'
bash /demo.sh
cp "$DB_BACKUP_DIR"/shopdb-*.sql.gz /tmp/verified.gz
mariadb -e 'DROP DATABASE shopdb'
if bash /demo.sh; then exit 1; fi
cmp /tmp/verified.gz "$DB_BACKUP_DIR"/shopdb-*.sql.gz
test -z "$(find "$DB_BACKUP_DIR" -name '*.tmp.*')"
gzip -dc /tmp/verified.gz | mariadb
test "$(mariadb -Nse 'SELECT id FROM shopdb.orders')" = 42
echo "PASS MariaDB dump, failure preservation and restore"
SQLTEST

# The container has a private network namespace. Only its own firewall changes.
docker run --rm -i --cap-add NET_ADMIN -v "$PWD/05-Security/configs/jail.local:/demo.local:ro" ubuntu:24.04 bash -seu <<'BAN'
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq --no-install-recommends fail2ban iptables python3-systemd
mkdir -p /var/log/nginx /run/fail2ban
touch /var/log/nginx/error.log /var/log/auth.log
cp /demo.local /etc/fail2ban/jail.local
fail2ban-client -t
# No journal daemon in this container. Exercise the same action with file input.
printf '[sshd]\nbackend = polling\nlogpath = /var/log/auth.log\n[nginx-http-auth]\nbackend = polling\n' >/etc/fail2ban/jail.d/zz-ci.local
fail2ban-client -x start
trap 'fail2ban-client stop' EXIT
ip=192.0.2.73
fail2ban-client set sshd banip "$ip"
for _ in {1..20}; do
  iptables -S f2b-sshd 2>/dev/null | grep -Fq "$ip/" && break
  sleep 1
done
iptables -S f2b-sshd | grep -F "$ip/"
fail2ban-client set sshd unbanip "$ip"
for _ in {1..20}; do
  iptables -S f2b-sshd | grep -Fq "$ip/" || break
  sleep 1
done
rules=$(iptables -S f2b-sshd)
[[ $rules != *"$ip/"* ]]
echo "PASS Fail2ban installed and removed the SSH rule"
BAN
