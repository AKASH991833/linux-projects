# Ticket 08: "Server-01 is slow"

**Symptom:** portal pages take 10 seconds; load average is 12 on 2 CPUs.

**Diagnosis (top down):**

```bash
uptime                          # load vs CPU count
ps -eo pid,user,%cpu,%mem,comm --sort=-%cpu | head    # who is burning CPU?
free -h                         # memory pressure?
vmstat 1 5                      # r/b columns: running vs blocked on I/O
iostat -xz 1 3                  # is a disk saturated? (sysstat package)
```

**Root cause found:** the backup script and a MariaDB report job both ran at
01:00; rsync saturated the disk and every web request queued behind it.

**Fix:** moved the report job to 04:00 and gave the backup low I/O priority.
The systemd timer already does this:

```
Nice=10
IOSchedulingClass=best-effort
IOSchedulingPriority=7
```

(in [../07-Automation-Monitoring/scripts/abc-backup.service](../07-Automation-Monitoring/scripts/abc-backup.service))

**Prevention:** stagger heavy jobs in the cron plan, keep Grafana CPU/load
graphs per server, alert on 15-min load above CPU count for 30 minutes.
