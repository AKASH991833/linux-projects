# Runbook: disk full

Symptom: app writes fail, "No space left on device", services logging errors.
1. `df -h` — which filesystem is at 100%?
2. `du -ah <mount> | sort -rh | head` — what ate it? (largest first)
3. `lsof +L1` — deleted-but-held files (space not freed until process restarts).
4. Fix: remove/rotate the runaway file (`logrotate -f`), or grow the volume.
5. Verify: `df -h` again + a test write.
Real drill capture: RHEL-Test/raw/46-drill-disk-full.txt
