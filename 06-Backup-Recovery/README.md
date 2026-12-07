# 06 - Backup and Recovery

**Recommended first exercise:** [verified full + incremental restore](verified-chain.md).
The older single-archive drill below does not validate a chained recovery.


## Goal

Lose any disk and still have the company back the same day. Rule of the
project: **a backup you have never restored is a hope, not a plan**, so the
restore drill is part of the setup, not an afterthought.

## The strategy

| What | How | Where | When |
|---|---|---|---|
| Full backup | tar level-0 ([backup.sh](scripts/backup.sh)) | Server-02 /backup | Sunday 01:00 |
| Incremental | tar snapshot-based | Server-02 /backup | Mon-Sat 01:00 |
| Mirror snapshots | rsync + hard links ([rsync-backup.sh](scripts/rsync-backup.sh)) | Server-02 | daily 02:00 |
| Restore TEST | [restore-drill.sh](scripts/restore-drill.sh) | sandbox dir | monthly |

## Real run: full, change a file, incremental, list

![backup run](screenshots/backup-run.png)

Raw capture: [../Screenshots/raw/06-backup-run.txt](../Screenshots/raw/06-backup-run.txt)

The incremental only holds what changed after the full, which is exactly how
production backups keep nights fast and disks small.

## The restore drill (DR test)

[restore-drill.sh](scripts/restore-drill.sh) restores the newest archive into
a sandbox and proves every file came back readable. Real run:

![restore drill](screenshots/restore-drill.png)

Raw capture: [../Screenshots/raw/06-restore-drill.txt](../Screenshots/raw/06-restore-drill.txt)

It is scheduled monthly from cron (see
[abc.crontab](../07-Automation-Monitoring/scripts/abc.crontab)), so restore
ability is tested before the day it is needed.

## Restore by hand (when a user deletes one file)

```bash
# find which archive has the file:
tar -tzf /backup/server-01_full_2026-11-23.tar.gz | grep records.txt
# restore just that path into a scratch dir:
mkdir /tmp/restore && tar -xzf /backup/server-01_inc_2026-11-27.tar.gz \
    -C /tmp/restore srv/company-data/hr/records.txt
```

The deleted-file ticket is
[Scenario 05](../08-Real-Scenarios/05-deleted-file-recovery.md).

## Schedule

See [07-Automation-Monitoring/scripts/abc.crontab](../07-Automation-Monitoring/scripts/abc.crontab)
and the systemd timer pair
[abc-backup.service](../07-Automation-Monitoring/scripts/abc-backup.service) +
[abc-backup.timer](../07-Automation-Monitoring/scripts/abc-backup.timer).
