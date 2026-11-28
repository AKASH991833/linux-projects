# 07 - Automation and Monitoring

## Goal

Stop doing repeatable work by hand, and know a server is sick before users do.

## Bash automation (scripts/)

| Script | What it automates |
|---|---|
| [user-onboard.sh](scripts/user-onboard.sh) | new employee: account, department group, forced password change, SSH dir, optional sudo (IT only) |
| [user-offboard.sh](scripts/user-offboard.sh) | leaver: lock, kill sessions, archive home, delete account |
| [sys-health.sh](scripts/sys-health.sh) | CPU/RAM/disk/services report with warn/crit thresholds |
| [log-watch.sh](scripts/log-watch.sh) | scans recent logs for errors, silent when clean |
| [backup.sh](../06-Backup-Recovery/scripts/backup.sh) | full + incremental backups with rotation |

The health script on a real run:

![sys-health](screenshots/sys-health.png)

Raw capture: [../Screenshots/raw/07-sys-health.txt](../Screenshots/raw/07-sys-health.txt)

The same account-creation flow on a real RHEL-family box (AlmaLinux 9.3
live session). Note `chage -l` showing the RHEL default of 99999 days,
which is exactly why the script forces 90:

![user management on AlmaLinux 9](screenshots/rhel-user-management.png)

Raw capture: [../Screenshots/raw/11-rhel-user-management.txt](../Screenshots/raw/11-rhel-user-management.txt)

## Scheduling: cron AND systemd timers

Same nightly backup, both ways, because interviewers ask for both:

- cron: [scripts/abc.crontab](scripts/abc.crontab) (goes to /etc/cron.d/abc)
- timer: [scripts/abc-backup.service](scripts/abc-backup.service) + [scripts/abc-backup.timer](scripts/abc-backup.timer)

```bash
sudo systemctl enable --now abc-backup.timer
systemctl list-timers abc-backup.timer     # when will it next run?
journalctl -u abc-backup.service           # what did it do last time?
```

Why a timer can be better: `Persistent=true` catches up a missed run after
downtime, and logs land in the journal per job.

## Ansible from Admin-01

[inventory.ini](ansible/inventory.ini) lists both servers;
[baseline.yml](ansible/baseline.yml) installs the package baseline, starts
firewalld, allows only ssh/http/https, deploys the hardened sshd_config,
sets SELinux enforcing and creates the backup cron jobs, on both servers at
once:

```bash
ansible-playbook -i ansible/inventory.ini ansible/baseline.yml
```

## Prometheus + Grafana (Server-01)

```bash
sudo dnf install -y prometheus grafana
# node_exporter on every machine for CPU/RAM/disk metrics:
sudo dnf install -y node_exporter && sudo systemctl enable --now node_exporter
# /etc/prometheus/prometheus.yml: add both servers as scrape targets
sudo systemctl enable --now prometheus grafana-server
sudo firewall-cmd --permanent --add-port=3000/tcp --add-port=9090/tcp && sudo firewall-cmd --reload
```

Grafana on http://server-01.abc.local:3000: dashboards for CPU, RAM, disk and
network per server, alert rule for disk > 85% (the same threshold
[sys-health.sh](scripts/sys-health.sh) uses).

## Zabbix alternative

If the company standardizes on Zabbix: `zabbix-server-mysql`,
`zabbix-web-mysql` and `zabbix-agent` packages on Rocky do the same job; the
concepts (agents, items, triggers, dashboards) map 1:1 to what the Prometheus
setup above demonstrates.
