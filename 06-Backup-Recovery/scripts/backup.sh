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
umask 077

# ---- Configuration (edit for your server) ----
BACKUP_SOURCES="${BACKUP_SOURCES:-/etc /home /var/www /srv/company-data}"
BACKUP_DIR="${BACKUP_DIR:-/backup}"
SNAPSHOT="${SNAPSHOT:-$BACKUP_DIR/backup.snar}"
RETENTION_DAYS="${RETENTION_DAYS:-14}"
HOST_TAG="$(hostname -s 2>/dev/null || uname -n)"  # minimal images may lack the hostname binary; uname -n always works
DATE_TAG="$(date -u +%F_%H-%M-%S-%N)"

log() { echo "[$(date '+%F %T')] $*"; }

usage() { grep '^#' "$0" | sed 's/^# \{0,1\}//'; exit 1; }

[[ $# -eq 1 ]] || usage
MODE="$1"

if [[ $MODE == full || $MODE == inc ]]; then
    read -r -a sources <<< "$BACKUP_SOURCES"
    (( ${#sources[@]} )) || usage
    destination=$(realpath -m -- "$BACKUP_DIR")
    snapshot_path=$(realpath -m -- "$SNAPSHOT")
    for source in "${sources[@]}"; do
        root=$(realpath -m -- "$source")
        if [[ "$destination/" == "${root%/}/"* || "$snapshot_path/" == "${root%/}/"* ]]; then
            echo "Refusing backup: destination or snapshot is inside source $source" >&2
            exit 2
        fi
    done
fi
mkdir -p -- "$BACKUP_DIR"

case "$MODE" in
  list)
    ls -lh "$BACKUP_DIR"/*.tar.gz 2>/dev/null || echo "  (none yet)"
    exit 0 ;;
  full|inc) ;;
  *) usage ;;
esac
[[ $RETENTION_DAYS =~ ^[0-9]+$ ]] || usage
exec 9>"$BACKUP_DIR/.backup.lock"
flock -n 9 || { echo "Backup already running" >&2; exit 75; }

base="${HOST_TAG}_${MODE}_${DATE_TAG}.tar.gz"
archive="$BACKUP_DIR/$base"
stage=$(mktemp -d -- "$BACKUP_DIR/.stage.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
trap 'exit 1' HUP INT TERM
manifest="$stage/$base.chain"
: > "$manifest"
if [[ $MODE == inc ]]; then
    if [[ ! -f $SNAPSHOT || ! -s $SNAPSHOT.chain ]]; then
        echo "Start a new full backup before taking incrementals" >&2
        exit 2
    fi
    if [[ ! -f $SNAPSHOT.sha256 ]] || ! sha256sum --quiet -c "$SNAPSHOT.sha256"; then
        echo "Snapshot state inconsistent. Start a new full backup." >&2
        exit 2
    fi
    cp -- "$SNAPSHOT" "$stage/snapshot"
    cp -- "$SNAPSHOT.chain" "$manifest"
    (cd "$BACKUP_DIR" && sha256sum --check --quiet -) < "$manifest"
fi

log "Creating $MODE backup"
tar --create --gzip --file="$stage/$base" --listed-incremental="$stage/snapshot" \
    --exclude-caches --one-file-system -- "${sources[@]}"
gzip -t -- "$stage/$base"
tar -tzf "$stage/$base" >/dev/null
(cd "$stage" && sha256sum -- "$base") >> "$manifest"
cp -- "$manifest" "$stage/current"
mv -T -- "$manifest" "$archive.chain"
mv -T -- "$stage/$base" "$archive"
mv -T -- "$stage/current" "$SNAPSHOT.chain"
mv -T -- "$stage/snapshot" "$SNAPSHOT"
sha256sum -- "$SNAPSHOT" "$SNAPSHOT.chain" > "$stage/state.sha256"
mv -T -- "$stage/state.sha256" "$SNAPSHOT.sha256"
log "Verified $MODE backup written: $archive"

# Retain every dependency of a recent restore point and of the active chain.
# Unmanaged legacy archives are never pruned automatically.
(
    cd "$BACKUP_DIR"
    keep=$(mktemp .keep.XXXXXXXX)
    trap 'rm -f -- "$keep"' EXIT
    cat "$base.chain" > "$keep"
    find . -maxdepth 1 -type f -name "${HOST_TAG}_*.tar.gz.chain" ! -mtime "+$RETENTION_DAYS" \
        -exec cat {} + >> "$keep"
    while IFS= read -r -d '' item; do
        [[ -f $item.chain ]] || continue
        if grep -Fq -- "  ${item#./}" "$keep"; then continue; else
            [[ $? -eq 1 ]] || exit 1
            rm -f -- "$item" "$item.chain"
        fi
    done < <(find . -maxdepth 1 -type f -name "${HOST_TAG}_*.tar.gz" -mtime "+$RETENTION_DAYS" -print0)
)
