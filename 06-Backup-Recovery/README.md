# 06 - Backup and Recovery

## Goal

Lose any disk and still have the company back the same day. Rule of the
project: **a backup you have never restored is a hope, not a plan**, so the
restore drill is part of the setup, not an afterthought.

## The strategy

| What | How | Where | When |
|---|---|---|---|
| Full backup | tar level-0 ([backup.sh](scripts/backup.sh)) | Local /backup | Sunday 01:00 |
| Incremental | tar snapshot-based | Local /backup | Mon-Sat 01:00 |
| Mirror snapshots | rsync + hard links ([rsync-backup.sh](scripts/rsync-backup.sh)) | Server-02 | daily 02:00 |
| Restore TEST | [restore-drill.sh](scripts/restore-drill.sh) | sandbox dir | monthly |

## Real run: full, change a file, incremental, list

![backup run](screenshots/backup-run.png)

Raw capture: [../Screenshots/raw/06-backup-run.txt](../Screenshots/raw/06-backup-run.txt)

The incremental only holds what changed after the full, which is exactly how
production backups keep nights fast and disks small.

## The restore drill (DR test)

[restore-drill.sh](scripts/restore-drill.sh) now replays the complete chain and checks each file. This historical capture shows the earlier readability check:

![restore drill](screenshots/restore-drill.png)

Raw capture: [../Screenshots/raw/06-restore-drill.txt](../Screenshots/raw/06-restore-drill.txt)

It is scheduled monthly from cron (see
[abc.crontab](../07-Automation-Monitoring/scripts/abc.crontab)), so restore
ability is tested before the day it is needed.

## Verified recovery points

Keep [recovery.py](scripts/recovery.py) beside both shell entry points. Use Python
3.9+, GNU tar, gzip, a private backup directory and trusted archives only. The
default source directories are /etc, /home, /var/www and /srv/company-data.
All must exist. BACKUP_SOURCES accepts space-separated absolute directories.
Choose stable data or use an application-consistent snapshot for live databases.

**Migration** — retain old archives and create a new full backup before using
incrementals. The previous shared SNAPSHOT is no longer used. Legacy archives
lack a manifest and cannot pass verified restore. Restore those separately
with GNU tar in generation order into a fresh directory. The new tooling never
rotates legacy files.

```bash
cd 06-Backup-Recovery/scripts
sudo bash backup.sh full
sudo bash backup.sh inc
sudo bash backup.sh list
sudo bash restore-drill.sh
# For a specific earlier point, pass its full .tar.gz path as the argument.
```

- Keep the .json and .snar sidecars alongside each .tar.gz. The hidden host
  pointer selects the latest published point. A failed backup leaves that
  pointer untouched. The directory lock rejects overlapping jobs.
- The script compares the source inventory before and after archiving.
  It reads all regular files on every run, so budget for disk I/O.
- Restore checks the SHA-256 digest of each archive, replays deletions with GNU
  tar and compares the resulting paths, file hashes and link targets. This
  checks data consistency, not metadata, ACLs or authenticity. Protect the
  manifests with the same care as the data.
- Successful drills leave private review directories under RESTORE_ROOT.
  Remove them after inspection. RETENTION_DAYS defaults to 14. Rotation keeps
  each generation until its newest member expires and a newer full exists.
- The Ansible timer uses auto mode for the first full, weekly fulls and
  incrementals between them. Do not also install the sample cron jobs.
  Review any manually configured schedules before enabling the timer.

[Deleted-file exercise](../08-Real-Scenarios/05-deleted-file-recovery.md) ·
[Offsite restic backups](../18-Backup-DR/) · [Automated checks](../tests/test_recovery.py)
