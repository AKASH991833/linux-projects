#!/bin/bash
# db-backup.sh - consistent logical dump of shopdb, gzipped, dated.
# Creates the destination dir first (the original version died with
# "No such file or directory" on a fresh server - found by the Distro-Test
# matrix, 2026-11-28) and fails loudly if the dump breaks mid-pipe.
set -euo pipefail
mkdir -p /srv/backups/db
mariadb-dump --single-transaction --databases shopdb | gzip > /srv/backups/db/shopdb-$(date +%F).sql.gz
echo "dump written: /srv/backups/db/shopdb-$(date +%F).sql.gz ($(du -h /srv/backups/db/shopdb-$(date +%F).sql.gz | cut -f1))"
