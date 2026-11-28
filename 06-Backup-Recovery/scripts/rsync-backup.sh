#!/usr/bin/env bash
# rsync-backup.sh - Mirror + snapshot backups to the secondary server (Server-02).
# Produces timestamped snapshots using hard links, so each snapshot looks like a
# full copy but only changed files use extra disk space.
#
# Usage:
#   ./rsync-backup.sh                 # uses config below
#   DRY_RUN=1 ./rsync-backup.sh       # show what would happen, change nothing
#
# Cron example (every night 2 AM):
#   0 2 * * * /opt/abc-scripts/rsync-backup.sh >> /var/log/abc-rsync.log 2>&1
set -euo pipefail

SOURCE="${SOURCE:-/srv/company-data/}"           # trailing slash = copy contents
DEST_HOST="${DEST_HOST:-server-02.abc.local}"    # secondary server
DEST_USER="${DEST_USER:-backup}"
DEST_ROOT="${DEST_ROOT:-/backup/snapshots/$(hostname -s 2>/dev/null || hostname)}"
KEEP="${KEEP:-7}"                                # snapshots to keep
DRY_RUN="${DRY_RUN:-0}"

log() { echo "[$(date '+%F %T')] $*"; }

SSH="ssh -o BatchMode=yes -o ConnectTimeout=10"
RSYNC_OPTS=(-a --mkpath --delete --human-readable --itemize-changes)  # --mkpath: create DEST_ROOT if missing (rsync >= 3.2.3)
[[ "$DRY_RUN" == "1" ]] && RSYNC_OPTS+=(--dry-run) && log "DRY RUN - nothing will change"

TODAY="$(date +%F)"
DEST="$DEST_USER@$DEST_HOST:$DEST_ROOT/$TODAY"

log "Finding previous snapshot for hard-link reference"
LATEST="$($SSH "$DEST_USER@$DEST_HOST" "ls -1d $DEST_ROOT/*/ 2>/dev/null | sort | tail -1" || true)"
LINK_DEST=()
if [[ -n "$LATEST" ]]; then
  log "Linking unchanged files against $LATEST"
  LINK_DEST=(--link-dest="$LATEST")
fi

log "Syncing $SOURCE -> $DEST"
rsync "${RSYNC_OPTS[@]}" "${LINK_DEST[@]}" -e "$SSH" "$SOURCE" "$DEST/"

if [[ "$DRY_RUN" != "1" ]]; then
  log "Pruning old snapshots (keeping last $KEEP)"
  $SSH "$DEST_USER@$DEST_HOST" \
    "ls -1d $DEST_ROOT/*/ | sort | head -n -$KEEP | xargs -r rm -rf"
fi
log "Done."
