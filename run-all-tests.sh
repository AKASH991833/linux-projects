#!/usr/bin/env bash
# run-all-tests.sh - Run every testable script in this repo on the local
# machine and save each raw output to ./test-output/.
# Safe by design: read-only checks plus changes only a lab/VM should get
# (a test user created and removed, backups into /backup, a disk IMAGE file).
# Do NOT run on a machine you care about - use a practice VM.
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="${1:-$HERE/test-output}"
mkdir -p "$OUT"

run() {
  name=$1; shift
  {
    echo "# cmd: $*"
    echo "# captured: $(date -Is)"
    echo "# host: $(hostname) | $(lsb_release -ds 2>/dev/null || uname -sr)"
    echo
    rc=0
    "$@" || rc=$?
    echo
    echo "# exit code: $rc"
  } > "$OUT/$name.txt" 2>&1
  echo "== $name -> $OUT/$name.txt"
}

run 01-sys-health          "bash $HERE/07-Automation-Monitoring/scripts/sys-health.sh"
run 02-disk-image          "bash $HERE/03-Storage-Management/scripts/disk-image-practice.sh ~/practice-disk.img 512; rm -f ~/practice-disk.img ~/p1.img ~/p2.img"
run 03-security-audit      "sudo -n bash $HERE/05-Security/scripts/security-audit.sh"
run 04-user-onboard        "sudo -n bash $HERE/07-Automation-Monitoring/scripts/user-onboard.sh testuser 'Test User' it --sudo; id testuser"
run 05-user-offboard       "sudo -n bash $HERE/07-Automation-Monitoring/scripts/user-offboard.sh testuser; id testuser"
run 06-backup-full         "sudo -n env BACKUP_SOURCES='/etc /home' BACKUP_DIR=/backup bash $HERE/06-Backup-Recovery/scripts/backup.sh full"
run 07-backup-inc          "sudo -n env BACKUP_SOURCES='/etc /home' BACKUP_DIR=/backup bash $HERE/06-Backup-Recovery/scripts/backup.sh inc"
run 08-restore-drill       "sudo -n bash $HERE/06-Backup-Recovery/scripts/restore-drill.sh"
run 09-log-watch           "sudo -n bash $HERE/07-Automation-Monitoring/scripts/log-watch.sh 60"

echo
echo "Done. Review the raw outputs in $OUT"
echo "Not run here (need extra machines or hardware, see the folder READMEs):"
echo "  - rsync-backup.sh      (needs Server-02; DEST_HOST=localhost simulates it)"
echo "  - lvm-setup.sh --apply (needs a spare disk)"
echo "  - ansible baseline     (RHEL-family: dnf/firewalld; run on Rocky/Alma)"
