#!/usr/bin/env bash
# backup.sh - Full and incremental backup for ABC Technologies servers.
# Uses tar with a snapshot file for GNU incremental backups, plus rotation.
# Tested on Rocky Linux 9 / Ubuntu 22.04. Run as root for system paths.
#
# Usage:
#   sudo ./backup.sh full                 # new full backup (level 0)
#   sudo ./backup.sh inc                  # incremental (changes since last run)
#   sudo ./backup.sh list                 # list existing backups
#
# Cron example (full on Sunday 1 AM, incremental Mon-Sat 1 AM):
#   0 1 * * 0  /opt/abc-scripts/backup.sh full >> /var/log/abc-backup.log 2>&1
#   0 1 * * 1-6 /opt/abc-scripts/backup.sh inc >> /var/log/abc-backup.log 2>&1
set -euo pipefail

# ---- Configuration (edit for your server) ----
BACKUP_SOURCES="${BACKUP_SOURCES:-/etc /home /var/www /srv/company-data}"
BACKUP_DIR="${BACKUP_DIR:-/backup}"
SNAPSHOT="${SNAPSHOT:-$BACKUP_DIR/backup.snar}"
RETENTION_DAYS="${RETENTION_DAYS:-14}"
HOST_TAG="$(hostname -s 2>/dev/null || uname -n)"  # minimal images may lack the hostname binary; uname -n always works
DATE_TAG="$(date +%F_%H-%M)"

log() { echo "[$(date '+%F %T')] $*"; }

usage() { grep '^#' "$0" | sed 's/^# \{0,1\}//'; exit 1; }

[[ $# -eq 1 ]] || usage
MODE="$1"

if [[ $MODE == full || $MODE == inc ]]; then
    read -r -a sources <<< "$BACKUP_SOURCES"
    (( ${#sources[@]} )) || usage
    destination=$(realpath -m -- "$BACKUP_DIR")
    for source in "${sources[@]}"; do
        root=$(realpath -m -- "$source")
        if [[ "$destination/" == "${root%/}/"* ]]; then
            echo "Refusing backup: $BACKUP_DIR is inside source $source" >&2
            exit 2
        fi
    done
fi
mkdir -p -- "$BACKUP_DIR"

case "$MODE" in
  full)
    # A full backup resets the snapshot file, so the next incremental starts fresh.
    ARCHIVE="$BACKUP_DIR/${HOST_TAG}_full_${DATE_TAG}.tar.gz"
    log "Starting FULL backup of: $BACKUP_SOURCES"
    rm -f "$SNAPSHOT"
    tar --create --gzip --file="$ARCHIVE" --listed-incremental="$SNAPSHOT" \
        --exclude-caches --one-file-system -- "${sources[@]}"
    log "Full backup written: $ARCHIVE ($(du -h "$ARCHIVE" | cut -f1))"
    ;;
  inc)
    ARCHIVE="$BACKUP_DIR/${HOST_TAG}_inc_${DATE_TAG}.tar.gz"
    if [[ ! -f "$SNAPSHOT" ]]; then
      log "No snapshot file found - run '$0 full' first."
      exit 2
    fi
    log "Starting INCREMENTAL backup of: $BACKUP_SOURCES"
    tar --create --gzip --file="$ARCHIVE" --listed-incremental="$SNAPSHOT" \
        --exclude-caches --one-file-system -- "${sources[@]}"
    log "Incremental backup written: $ARCHIVE ($(du -h "$ARCHIVE" | cut -f1))"
    ;;
  list)
    log "Backups in $BACKUP_DIR:"
    ls -lh "$BACKUP_DIR"/*.tar.gz 2>/dev/null || echo "  (none yet)"
    exit 0
    ;;
  *)
    usage
    ;;
esac

# ---- Rotation: delete archives older than RETENTION_DAYS ----
log "Rotating backups older than $RETENTION_DAYS days"
find "$BACKUP_DIR" -name "${HOST_TAG}_*.tar.gz" -mtime "+$RETENTION_DAYS" -print -delete

# ---- Verify the archive we just wrote is readable ----
log "Verifying archive integrity"
tar --list --file="$ARCHIVE" >/dev/null
log "OK: $ARCHIVE is readable. Done."
