# 09 - Log Management

## Goal

Every important event lands in a log that is rotated, searchable and
centralized on Server-02, and brute force gets answered automatically.

## The pieces

| Tool | Job | Config here |
|---|---|---|
| journalctl | read systemd journal per service and per boot | (commands below) |
| rsyslog | classic text logs + forwarding to Server-02 | [configs/50-abc.conf](configs/50-abc.conf) |
| logrotate | stop logs from eating the disk | [configs/abc-tech.logrotate](configs/abc-tech.logrotate) |
| fail2ban | read logs, ban attackers | [../05-Security/configs/jail.local](../05-Security/configs/jail.local) |

## journalctl: the daily commands

```bash
journalctl -u sshd --since today        # one service, today
journalctl -p err --since '-1 hour'     # errors only, last hour
journalctl -b -1 -e                     # end of the PREVIOUS boot (crash triage)
journalctl --disk-usage                 # how much space the journal eats
journalctl --vacuum-size=200M           # trim it
journalctl -f                           # follow live, like tail -f
```

## rsyslog: central logging

Server-02 collects; everyone forwards. Config:
[configs/50-abc.conf](configs/50-abc.conf). Result: auth and error logs from
every machine land in /var/log/remote/<hostname>/ on Server-02, so a dead or
compromised server still has its logs somewhere safe.

## logrotate

[configs/abc-tech.logrotate](configs/abc-tech.logrotate): weekly, 12 weeks,
compressed, and rsyslog is told to reopen files after rotation. Test safely
with `logrotate -d` (dry run) before `-f` (force).

## Reading a web access log (real run)

Top visitors, status-code mix and brute-force suspects from a real analysis
run:

![log analysis](screenshots/log-analysis.png)

Raw capture: [../Screenshots/raw/09-log-analysis.txt](../Screenshots/raw/09-log-analysis.txt)

The 401/403 lines against /wp-login.php from one IP are a classic WordPress
brute force scan; fail2ban's nginx jail answers those automatically.

## fail2ban + logrotate gotcha

After rotation, fail2ban must follow the new file; the jail here uses
`backend = systemd` (reads the journal), so rotation cannot blind it.
