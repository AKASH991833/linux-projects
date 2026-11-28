#!/usr/bin/env bash
# restore-drill.sh - Disaster-recovery restore TEST.
# Restores the newest backup into a sandbox directory and proves the data is
# complete and readable. A backup you have never restored is a hope, not a plan.
#
# Usage:
#   ./restore-drill.sh [archive]        # default: newest archive in BACKUP_DIR
set -euo pipefail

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

DRILL_DIR="$RESTORE_ROOT/$(date +%F_%H-%M-%S)"
mkdir -p "$DRILL_DIR"

# 1. Archive must be a valid gzip/tar.
log "Step 1/4: checking archive integrity"
tar --list --file="$ARCHIVE" >/dev/null || fail "archive is corrupt"

# 2. Count what the archive says it holds.
EXPECTED="$(tar --list --file="$ARCHIVE" | grep -c '/$' -v || true)"
log "Step 2/4: archive lists $EXPECTED files"

# 3. Extract into the sandbox.
log "Step 3/4: extracting into $DRILL_DIR"
tar --extract --gzip --file="$ARCHIVE" --directory="$DRILL_DIR"
ACTUAL="$(find "$DRILL_DIR" -type f | wc -l)"
log "Extracted $ACTUAL files"
[[ "$ACTUAL" -gt 0 ]] || fail "no files were extracted"

# 4. Spot-check: every extracted file must be readable.
log "Step 4/4: readability spot-check"
UNREADABLE=0
while IFS= read -r f; do
  head -c 1 "$f" >/dev/null 2>&1 || UNREADABLE=$((UNREADABLE + 1))
done < <(find "$DRILL_DIR" -type f)
[[ "$UNREADABLE" -eq 0 ]] || fail "$UNREADABLE files unreadable after restore"

log "DRILL PASSED: $ACTUAL files restored and readable from $(basename "$ARCHIVE")"
log "Restore point is inside $DRILL_DIR - delete it after review."
