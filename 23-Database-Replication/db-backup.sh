#!/bin/bash
# db-backup.sh - consistent logical dump of shopdb, gzipped, dated.
# Creates the destination dir first (the original version died with
# "No such file or directory" on a fresh server - found by the Distro-Test
# matrix, 2026-11-28) and fails loudly if the dump breaks mid-pipe.
set -euo pipefail
umask 077
dir="${DB_BACKUP_DIR:-/srv/backups/db}"
mkdir -p -- "$dir"
OUT="$dir/shopdb-$(date +%F).sql.gz"
tmp=$(mktemp -- "$OUT.tmp.XXXXXXXX")
trap 'rm -f -- "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
mariadb-dump --single-transaction --databases shopdb | gzip > "$tmp"
gzip -t -- "$tmp"
mv -fT -- "$tmp" "$OUT"
echo "dump written: $OUT ($(du -h "$OUT" | cut -f1))"
