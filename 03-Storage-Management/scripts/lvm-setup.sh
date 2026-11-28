#!/usr/bin/env bash
# lvm-setup.sh - Build the company-data LVM layout on a fresh second disk.
# ABC layout: pv on /dev/sdb -> vg_data -> lv_shared (10G), lv_backup (20G).
# Run as root on Server-01. Safe by default: prints the plan unless --apply.
set -euo pipefail

DISK="${DISK:-/dev/sdb}"
VG="${VG:-vg_data}"
APPLY=0
[[ "${1:-}" == "--apply" ]] && APPLY=1

# NOTE: an if/then, not [[ ]] && ... - under set -e the && form returns 1 when
# APPLY=0 and killed the safe dry-run after the first line (found by the
# Distro-Test matrix, 2026-11-28).
run() { echo "+ $*"; if [[ $APPLY -eq 1 ]]; then eval "$*"; fi; return 0; }

echo "LVM plan for $DISK (run with --apply to execute):"
run "pvcreate $DISK"
run "vgcreate $VG $DISK"
run "lvcreate -L 10G -n lv_shared $VG"
run "lvcreate -L 20G -n lv_backup $VG"
run "mkfs.xfs /dev/$VG/lv_shared"
run "mkfs.xfs /dev/$VG/lv_backup"
run "mkdir -p /srv/company-data /backup"
run "mount /dev/$VG/lv_shared /srv/company-data"
run "mount /dev/$VG/lv_backup /backup"
echo
echo "Then add to /etc/fstab (use UUIDs from blkid):"
echo "  /dev/$VG/lv_shared  /srv/company-data  xfs  defaults  0 0"
echo "  /dev/$VG/lv_backup  /backup            xfs  defaults  0 0"
[[ $APPLY -eq 1 ]] || echo "(dry run only - nothing changed)"
