#!/usr/bin/env bash
# restore-drill.sh - Disaster-recovery restore TEST.
# Restores the newest backup into a sandbox directory and proves the data is
# complete and readable. A backup you have never restored is a hope, not a plan.
#
# Usage:
#   ./restore-drill.sh [archive]        # default: newest archive in BACKUP_DIR
set -euo pipefail
umask 077

BACKUP_DIR="${BACKUP_DIR:-/backup}"
RESTORE_ROOT="${RESTORE_ROOT:-/tmp/restore-drill}"
ARCHIVE="${1:-}"

log() { echo "[$(date '+%F %T')] $*"; }
fail() { echo "DRILL FAILED: $*" >&2; exit 1; }

if [[ -z "$ARCHIVE" ]]; then
  ARCHIVE="$(ls -1t "$BACKUP_DIR"/*.tar.gz 2>/dev/null | head -1 || true)"
fi
[[ -n "$ARCHIVE" && -f "$ARCHIVE" ]] || fail "no backup archive found in $BACKUP_DIR"
log "Testing restore of: $ARCHIVE"

mkdir -p -- "$RESTORE_ROOT"
DRILL_DIR=$(mktemp -d -- "$RESTORE_ROOT/drill.XXXXXXXX")
dir=$(dirname -- "$ARCHIVE")
name=${ARCHIVE##*/}
if [[ -f $ARCHIVE.chain ]]; then
  mapfile -t entries < "$ARCHIVE.chain"
  (( ${#entries[@]} )) || fail "empty manifest"
  files=()
  for entry in "${entries[@]}"; do
    [[ $entry =~ ^[0-9a-f]{64}[[:space:]]{2}([a-zA-Z0-9._-]+\.tar\.gz)$ ]] || fail "bad manifest"
    files+=("${BASH_REMATCH[1]}")
  done
  [[ ${files[0]} == *_full_* && ${files[-1]} == "$name" ]] || fail "wrong chain"
  (cd "$dir" && sha256sum --check --quiet -) < "$ARCHIVE.chain" || fail "chain integrity"
  for part in "${files[@]}"; do
    log "Replaying $part"
    tar -xzf "$dir/$part" --listed-incremental=/dev/null --no-same-owner -C "$DRILL_DIR"
  done
else
  [[ $name != *_inc_* && $name != *_full_????-??-??_??-??-??-?????????.tar.gz ]] || fail "missing chain manifest"
  log "Legacy archive without checksum"
  tar -xzf "$ARCHIVE" --no-same-owner -C "$DRILL_DIR"
fi
ACTUAL="$(find "$DRILL_DIR" -type f | wc -l)"
log "Extracted $ACTUAL files"
[[ "$ACTUAL" -gt 0 ]] || fail "no files were extracted"

# 4. Spot-check: every extracted file must be readable.
log "Readability check"
UNREADABLE=0
while IFS= read -r f; do
  head -c 1 "$f" >/dev/null 2>&1 || UNREADABLE=$((UNREADABLE + 1))
done < <(find "$DRILL_DIR" -type f)
[[ "$UNREADABLE" -eq 0 ]] || fail "$UNREADABLE files unreadable after restore"

log "DRILL PASSED: $ACTUAL files restored and readable from $(basename "$ARCHIVE")"
log "Restore point is inside $DRILL_DIR - delete it after review."
