#!/bin/bash
# ABC backup: local restic repo + offsite copy to the second VM + retention + check
set -euo pipefail
export RESTIC_PASSWORD_FILE=/root/.restic-pass
LOCAL=/srv/restic-repo
OFFSITE=sftp:ubuntu@13.200.47.239:/home/ubuntu/restic-repo
SFTP_CMD="ssh ubuntu@13.200.47.239 -i /root/.ssh/log-tunnel -o StrictHostKeyChecking=accept-new -s sftp"

restic -r "$LOCAL" backup /srv/abc-data --tag daily
restic --repo "$OFFSITE" -o sftp.command="$SFTP_CMD" copy --from-repo "$LOCAL" --password-file2 "$RESTIC_PASSWORD_FILE"
restic -r "$LOCAL" forget --keep-daily 7 --keep-weekly 4 --prune
restic -r "$LOCAL" check
