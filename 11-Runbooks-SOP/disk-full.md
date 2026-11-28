# SOP: Disk-full alert

1. Which mount: `df -h`
2. Which directory: `sudo du -h --max-depth=2 /var | sort -rh | head`
3. Which files: `sudo find /var -xdev -type f -size +100M -ls`
4. Know WHAT each big file is before touching it. Rules:
   - live log: truncate with `: > file` (deleting a held file frees nothing)
   - journald: `sudo journalctl --vacuum-size=200M`
   - old backups: confirm a newer full exists, then delete the oldest
   - anything you cannot identify: STOP and ask the owner
5. Fix the cause (logrotate entry, log level, quota), not just the symptom.

Real triage run: [../08-Real-Scenarios/02-disk-100-percent.md](../08-Real-Scenarios/02-disk-100-percent.md)

**You know it worked when:** the mount is under 85% and the cause has a
permanent fix or a ticket.
