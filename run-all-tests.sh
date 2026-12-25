#!/usr/bin/env bash
# Run only on a disposable lab VM with noninteractive sudo.
# The user lifecycle test changes local accounts and may create the it group.
set -uo pipefail
umask 077
HERE="$(cd "$(dirname "$0")" && pwd)" || exit 1
OUT="${1:-$HERE/test-output}"
mkdir -p -- "$OUT" || exit 1
work=$(mktemp -d /tmp/linux-lab.XXXXXXXXXX) || exit 1
trap 'rm -rf -- "$work"' EXIT
failed=0
scripts="$HERE/07-Automation-Monitoring/scripts"
backup="$HERE/06-Backup-Recovery/scripts"
account="lab${work##*.}"
account=${account,,}
created=0

run() {
  local name=$1 rc=0
  shift
  {
    printf '# cmd:'
    printf ' %q' "$@"
    printf '\n# captured: %s\n' "$(date -Is)"
    echo "# host: $(hostname) | $(lsb_release -ds 2>/dev/null || uname -sr)"
    echo
    "$@" || rc=$?
    echo
    echo "# exit code: $rc"
  } > "$OUT/$name.txt" 2>&1 || rc=1
  if (( rc != 0 )); then failed=1; fi
  echo "== $name ($rc) -> $OUT/$name.txt"
}

disk_image() (
  cd "$work" || exit 1
  bash "$HERE/03-Storage-Management/scripts/disk-image-practice.sh" "$work/practice-disk.img" 512
)

onboard() {
  if id "$account" &>/dev/null || [[ -e /home/$account ]]; then return 1; fi
  sudo -n bash "$scripts/user-onboard.sh" "$account" 'Test User' it |
    sed '/^First password/d' || return $?
  created=1
  id "$account"
}

offboard() {
  if (( ! created )); then echo "Skipped because onboarding failed"; return 1; fi
  sudo -n env ARCHIVE_DIR="$work" bash "$scripts/user-offboard.sh" "$account" || return $?
  if id "$account" &>/dev/null; then echo "Account still exists"; return 1; fi
  echo "Account removed"
}

run 01-sys-health bash "$scripts/sys-health.sh"
run 02-disk-image disk_image
run 03-security-audit sudo -n bash "$HERE/05-Security/scripts/security-audit.sh"
run 04-user-onboard onboard
run 05-user-offboard offboard

mkdir "$work/source" || exit 1
echo baseline > "$work/source/check.txt"
export BACKUP_DIR="$work/backups" BACKUP_SOURCES="$work/source" SNAPSHOT="$work/backups/backup.snar"
run 06-backup-full bash "$backup/backup.sh" full
echo change > "$work/source/change.txt"
run 07-backup-inc bash "$backup/backup.sh" inc
run 08-restore-drill env RESTORE_ROOT="$work/restore" bash "$backup/restore-drill.sh" "$BACKUP_DIR"/*_full_*.tar.gz
run 09-log-watch sudo -n bash "$scripts/log-watch.sh" 60
echo "Review individual exit codes in $OUT"
exit "$failed"
