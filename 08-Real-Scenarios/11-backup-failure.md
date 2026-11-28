# Ticket 11: "Last night's backup failed"

**Symptom:** 08:00 health mail: no new file in /backup since Friday.

**Diagnosis:**

```bash
# cron ran it; what did it say?
grep backup /var/log/cron | tail -5
tail -30 /var/log/abc-backup.log
# the classic causes, in order of likelihood:
df -h /backup                                # 1. backup disk full
ssh backup@server-02.abc.local true          # 2. ssh key expired/unreachable
ls -ld /backup                               # 3. mount missing after reboot
mount | grep backup
```

**Root cause found:** Server-02 rebooted for the kernel update (Ticket 04)
and /backup is an LVM mount listed in fstab with a typo (`defauts`), so it
never mounted; the rsync wrote into the empty mountpoint directory on the
root disk instead.

**Fix:**

```bash
sudo vi /etc/fstab            # fix the typo
sudo mount -a && findmnt /backup
# move the stranded files, then rerun tonight's job by hand:
sudo /opt/abc-scripts/backup.sh inc
```

**Prevention:** after ANY fstab edit, `sudo findmnt --verify` and
`sudo mount -a` (this check is now in the
[fstab SOP](../11-Runbooks-SOP/fstab-change.md)). Monitoring now alerts when
the newest backup is older than 25 hours, not only when the script errors.
