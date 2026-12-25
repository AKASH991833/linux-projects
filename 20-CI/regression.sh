#!/usr/bin/env bash
# No root, real accounts, database, or production data required.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/bin" "$tmp/src"
export PATH="$tmp/bin:$PATH" DB_BACKUP_DIR="$tmp/db output"
cat > "$tmp/bin/mariadb-dump" <<'DUMP'
#!/bin/bash
echo "SQL content"
exit "${DUMP_RC:-0}"
DUMP
chmod +x "$tmp/bin/mariadb-dump"
db=23-Database-Replication/db-backup.sh
out="$DB_BACKUP_DIR/shopdb-$(date +%F).sql.gz"
DUMP_RC=2 bash "$db" && exit 1
[[ ! -e $out ]]
bash "$db"
gzip -dc "$out" | grep -qx 'SQL content'
cp "$out" "$tmp/good"
DUMP_RC=2 bash "$db" && exit 1
cmp "$out" "$tmp/good"
[[ -z $(find "$DB_BACKUP_DIR" -name '*.tmp.*') ]]
echo "PASS database publication"

backup=06-Backup-Recovery/scripts/backup.sh
export BACKUP_SOURCES="$tmp/src" BACKUP_DIR="$tmp/src/dest"
unset SNAPSHOT
ln -s "$tmp/src" "$tmp/link"
for dest in "$tmp/src" "$tmp/src/dest" "$tmp/link/sub" "$tmp/src/../src/sub"; do
  for mode in full inc; do
    BACKUP_DIR="$dest" bash "$backup" "$mode" > "$tmp/log" 2>&1 && exit 1
    grep -q 'Refusing backup' "$tmp/log"
  done
done
export BACKUP_DIR="$tmp/src-other"
echo original > "$tmp/src/file"
bash "$backup" full
echo changed > "$tmp/src/new"
bash "$backup" inc
tar -tzf "$BACKUP_DIR"/*_inc_*.tar.gz | grep -q '/new$'
echo "PASS nested destination rejection and sibling full/incremental"

lab="$tmp/checkout with spaces"
mkdir -p "$lab"
cp run-all-tests.sh "$lab/"
cp -r 06-Backup-Recovery "$lab/"
for f in 07-Automation-Monitoring/scripts/{sys-health,user-onboard,user-offboard,log-watch}.sh 03-Storage-Management/scripts/disk-image-practice.sh 05-Security/scripts/security-audit.sh; do
  mkdir -p "$lab/${f%/*}"
  echo 'exit 0' > "$lab/$f"
done
export ACCOUNT_FILE="$tmp/user"
cat > "$tmp/bin/sudo" <<'SUDO'
#!/bin/bash
[[ $1 == -n ]] || exit 1
shift
exec "$@"
SUDO
cat > "$tmp/bin/id" <<'ID'
#!/bin/bash
[[ -f $ACCOUNT_FILE && $(cat "$ACCOUNT_FILE") == "$1" ]]
ID
chmod +x "$tmp/bin/"{id,sudo}
scripts="$lab/07-Automation-Monitoring/scripts"
echo '[[ $2 == "Test User" && $3 == it ]] && echo "$1" > "$ACCOUNT_FILE"' > "$scripts/user-onboard.sh"
echo 'id "$1" && rm "$ACCOUNT_FILE"' > "$scripts/user-offboard.sh"
bash "$lab/run-all-tests.sh" "$tmp/reports"
[[ $(grep -hcx '# exit code: 0' "$tmp/reports"/*.txt | grep -cx 1) == 9 ]]
echo 'exit 17' > "$lab/03-Storage-Management/scripts/disk-image-practice.sh"
bash "$lab/run-all-tests.sh" "$tmp/failures" && exit 1
grep -qx '# exit code: 17' "$tmp/failures/02-disk-image.txt"
grep -qx '# exit code: 0' "$tmp/failures/09-log-watch.txt"
echo "PASS nine runner calls and failure propagation"

restore=06-Backup-Recovery/scripts/restore-drill.sh
export RESTORE_ROOT="$tmp/replay"
full=("$BACKUP_DIR"/*_full_*.tar.gz)
cp "$BACKUP_DIR/backup.snar" "$tmp/saved"
BACKUP_SOURCES="$tmp/missing" bash "$backup" full > "$tmp/error" 2>&1 && exit 1
cmp "$tmp/saved" "$BACKUP_DIR/backup.snar"
[[ -z $(find "$BACKUP_DIR" -name '.stage.*') ]]
flock "$BACKUP_DIR/.backup.lock" bash "$backup" full && exit 1
touch -d '40 days ago' "${full[0]}" "${full[0]}.chain"
rm "$tmp/src/file"
echo newest > "$tmp/src/latest"
bash "$backup" inc
latest=$(tail -1 "$BACKUP_DIR/backup.snar.chain" | cut -c67-)
bash "$restore" "$BACKUP_DIR/$latest"
roots=("$RESTORE_ROOT"/drill.*)
cmp "$tmp/src/latest" "${roots[0]}$tmp/src/latest"
cmp "$tmp/src/new" "${roots[0]}$tmp/src/new"
[[ ! -e ${roots[0]}$tmp/src/file ]]
echo corrupt >> "${full[0]}"
bash "$restore" "$BACKUP_DIR/$latest" > "$tmp/error" 2>&1 && exit 1
grep -q 'chain integrity' "$tmp/error"
bash "$backup" inc > "$tmp/error" 2>&1 && exit 1
echo 'PASS rollback, lock, retention, incremental replay, deletions and corruption detection'
