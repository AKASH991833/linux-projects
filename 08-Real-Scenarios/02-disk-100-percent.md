# Ticket 02: "Disk is 100% full on Server-01"

**Symptom:** monitoring alert: / at 96%. App errors "No space left on device".

**Diagnosis:** this screenshot is a real triage run on a live box (demo tree
standing in for /var/log):

![disk triage](screenshots/disk-full-triage.png)

Raw capture: [../Screenshots/raw/08-disk-full-triage.txt](../Screenshots/raw/08-disk-full-triage.txt)

```bash
df -h                                        # which mount?
sudo du -h --max-depth=2 /var | sort -rh | head   # which directory?
sudo find /var -xdev -type f -size +100M -ls      # which files?
```

**Root cause:** an app logging at debug level wrote 300 MB into
/var/log/huge-app.log; logrotate was never configured for it.

**Fix (safe order):**

1. Truncate, do not delete, a live log (`: > huge-app.log` keeps the app's
   file handle valid; deleting a held file frees nothing until restart).
2. Add the app to logrotate (see
   [../09-Log-Management/configs/abc-tech.logrotate](../09-Log-Management/configs/abc-tech.logrotate)).
3. Drop the app's log level from debug to info.

**Prevention:** logrotate entry for every app, disk alert at 85% (warning)
and 95% (critical) in Grafana, weekly `du` report in cron.

**If it is the journal, not an app:**

```bash
sudo journalctl --disk-usage
sudo journalctl --vacuum-size=200M
```
