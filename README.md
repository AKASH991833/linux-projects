# Linux Projects: Production-Level Server Infrastructure and Administration

A production-style Linux System Administration lab built around a fictional company,
**ABC Technologies Pvt. Ltd.** (50 employees, 5 departments, 2 Linux servers, an
admin workstation and a client desktop). Every task is documented the way a real
company would want it: the problem, the exact commands, the config files, and a
screenshot captured from a real run.

[![CI](https://github.com/AKASH991833/linux-projects/actions/workflows/ci.yml/badge.svg)](https://github.com/AKASH991833/linux-projects/actions/workflows/ci.yml)
![Sections](https://img.shields.io/badge/sections-29-orange)
![Scope](https://img.shields.io/badge/scope-sysadmin%20lab-2563eb)
![Scenarios](https://img.shields.io/badge/real%20scenarios-11-red)
![Distro list](https://img.shields.io/badge/Rocky%20%7C%20Alma%20%7C%20CentOS%20Stream%20%7C%20RHEL%20%7C%20Ubuntu%20%7C%20Debian%20%7C%20Fedora%20%7C%20Amazon%20Linux-lightgrey)

## Start here (2 minutes)

| If you want to see... | Open |
|---|---|
| Recover a real two-VM lab outage | [Service recovery exercise, timings and evidence](29-Service-Recovery/) |
| Run a verified incremental restore without root | `bash tests/backup-chain-smoke.sh`; [test matrix and raw logs](tests/README.md) |
| Interview-ready bullets, every claim linked to evidence | [RESUME.md](RESUME.md) |
| Earlier eight-distro results (see skips and environment limits) | [Distro-Test](Distro-Test/) |
| Historical RHEL VM and AWS lab evidence | [RHEL-Test](RHEL-Test/) and [AWS-Test](AWS-Test/) |
| Questions an interviewer asks from this exact setup | [INTERVIEW.md](INTERVIEW.md) |
| Learn each topic from zero | [LEARN.md](LEARN.md) |
| The CI pipeline (ShellCheck, Ansible syntax, evidence check) | [20-CI](20-CI/) |

Best proof screenshots (real runs, raw text next to each one):

| Monitoring | High availability | Incident drills |
|---|---|---|
| [![Prometheus and Grafana](15-Monitoring/screenshots/prometheus-grafana-health.png)](15-Monitoring/) | [![HAProxy round robin and VIP](17-High-Availability/screenshots/haproxy-roundrobin-vip.png)](17-High-Availability/) | [![Incident drills](22-Incident-Drills/screenshots/drills-evidence.png)](22-Incident-Drills/) |

The automated backup regression verifies that a full backup and two
incrementals restore exact file contents and deletions. It also forces a
corrupted or missing archive and checks that failed restores do not publish
partial data. This is a file-level recovery test, not a production
certification of the rest of the lab.

[![Verified recovery drill terminal evidence](tests/evidence/debian-13-native.png)](tests/evidence/debian-13-native.txt)

*Screenshot of rendered stdout from the Debian 13 run. Click for the
unaltered terminal transcript; each distro has its own evidence in the matrix.*

## The company

| Item | Detail |
|---|---|
| Company | ABC Technologies Pvt. Ltd. (fictional) |
| Employees | 50, across HR, Finance, Sales, IT, Operations |
| Server-01 | Rocky Linux 9: main server (web, database, file shares, monitoring) |
| Server-02 | Rocky Linux 9: backup server and central log collector |
| Admin-01 | Ubuntu: Ansible control node |
| Client-01 | Ubuntu Desktop: employee machine |
| Network | 192.168.10.0/24, gateway 192.168.10.1 |

![Network diagram](Network-Diagrams/abc-network.png)

## Repository map

| Folder | What it covers |
|---|---|
| [01-Server-Installation](01-Server-Installation/) | Rocky 9 install plan, partitioning scheme, post-install checks |
| [02-Network-Configuration](02-Network-Configuration/) | Static IP, DNS, DHCP, gateway, firewalld, ports, network troubleshooting |
| [03-Storage-Management](03-Storage-Management/) | MBR/GPT partitioning, LVM, filesystems, fstab, disk expansion, disk-full triage |
| [04-Services](04-Services/) | Apache, Nginx (reverse proxy + SSL), NFS, Samba, SSH |
| [05-Security](05-Security/) | SELinux, SSH hardening, firewall rules, SUID/SGID, ACLs, password policy, fail2ban |
| [06-Backup-Recovery](06-Backup-Recovery/) | Full/incremental backups, rsync snapshots, cron schedule, restore drill (DR test) |
| [07-Automation-Monitoring](07-Automation-Monitoring/) | Bash scripts, Ansible baseline, cron + systemd timers, Prometheus + Grafana |
| [08-Real-Scenarios](08-Real-Scenarios/) | 11 production tickets: symptom, diagnosis, root cause, fix, prevention |
| [09-Log-Management](09-Log-Management/) | rsyslog, journalctl, logrotate, fail2ban, central logging |
| [10-Patch-Management](10-Patch-Management/) | dnf updates, security-only patching, kernel updates, reboot planning |
| [11-Runbooks-SOP](11-Runbooks-SOP/) | Step-by-step SOPs a new hire can follow |
| [12-Docker-Basics](12-Docker-Basics/) | Containers for the same web stack: images, volumes, networks, compose |
| [13-Ansible-Automation](13-Ansible-Automation/) | The whole baseline as Ansible roles (common, users, sshd, backup), applied for real on RHEL 9.8, idempotent |
| [14-CIS-Hardening](14-CIS-Hardening/) | CIS scan + hardening loop on RHEL 9.8 |
| [15-Monitoring](15-Monitoring/) | Prometheus + node_exporter + Grafana, Alertmanager rules and a real receiver, proven by breaking node_exporter |
| [16-Central-Logging](16-Central-Logging/) | rsyslog collector + SSH tunnel + SELinux module |
| [17-High-Availability](17-High-Availability/) | HAProxy load balancer across both VMs + keepalived VIP |
| [18-Backup-DR](18-Backup-DR/) | restic backup + offsite copy + DR drill + runbook |
| [19-Identity-FreeIPA](19-Identity-FreeIPA/) | 389ds LDAP + SSSD cross-VM identity |
| [20-CI](20-CI/) | GitHub Actions pipeline: ShellCheck + Ansible syntax + evidence check |
| [21-Architecture](21-Architecture/) | System diagram + master runbook |
| [22-Incident-Drills](22-Incident-Drills/) | 4 real break-fix drills + runbooks |
| [23-Database-Replication](23-Database-Replication/) | MariaDB master (RHEL) to replica (Ubuntu) over SSH tunnel, GTID, live write proof, nightly backup/restore |
| [24-DNS-DHCP](24-DNS-DHCP/) | dnsmasq abc.local zone on both VMs + ISC dhcpd real lease to a netns client, 3 live bugs fixed |
| [25-HTTPS-LetsEncrypt](25-HTTPS-LetsEncrypt/) | Real Let's Encrypt cert, externally verified, renewal automation |
| [26-Safe-Patching](26-Safe-Patching/) | Live security-only patching run, kernel initramfs bug found and fixed, reboot + health proof |
| [27-Terraform](27-Terraform/) | Terraform live: validated free-tier AWS code + full local-provider workflow |
| [28-Containers](28-Containers/) | Rootless podman full cycle on RHEL 9.8, SELinux-confined, 2 real gotchas documented |
| [29-Service-Recovery](29-Service-Recovery/) | Two-node HTTP + SQLite outage exercise with verified failover, reconciled failback and incident evidence |
| [AWS-Test](AWS-Test/) | Historical AWS lab runs with raw captures; not required for the free regression |
| [RHEL-Test](RHEL-Test/) | Historical RHEL 9.8 VM runs with raw captures |
| [Distro-Test](Distro-Test/) | Historical eight-distro test matrix, including skips and container limitations |
| [tests](tests/) | Verified incremental-restore regression, current test matrix and evidence |
| [Network-Diagrams](Network-Diagrams/) | Lab architecture diagram |
| [Screenshots](Screenshots/) | Index of every screenshot plus the raw text capture behind each one |
| [Documentation](Documentation/) | Lab setup guide (2 VMs on an 8 GB laptop) |

**[RESUME.md](RESUME.md)**: interview-ready bullets and talking points, every claim linked to repo evidence.

## Quick start

```bash
git clone https://github.com/AKASH991833/linux-projects.git
cd linux-projects

# Try the scripts without root and without a spare disk:
bash 03-Storage-Management/scripts/disk-image-practice.sh   # partition a disk IMAGE, real mkfs
bash 07-Automation-Monitoring/scripts/sys-health.sh         # live health report

# Verify recovery using sample data, as an ordinary user:
bash tests/backup-chain-smoke.sh
```

## About the screenshots

Screenshots in this repo come from real command runs on a live Linux system.
Every PNG has its raw text capture next to it in
[Screenshots/raw](Screenshots/raw/), so nothing is staged: the commands really
ran and the output is verbatim. Where a task genuinely needs a second VM or
root-only hardware steps (installing the OS, attaching a physical disk), the
folder README marks it as a lab step and shows the exact commands instead of a
fake screenshot.

## What this project proves

- Install and verify a RHEL-family server, then harden it (SELinux, firewalld, SSH keys, fail2ban).
- Design storage with LVM and fix a full disk under pressure.
- Run a web stack end to end: Apache virtual hosts, Nginx as a TLS reverse proxy.
- Back up with tar and rsync, schedule it, and **prove restores work** with a monthly drill.
- Automate the boring parts: user on/offboarding, health checks, log watching, Ansible baseline.
- Work tickets like a production admin: diagnose, find root cause, fix, write prevention.

## Resume bullets (only what is actually in this repo)

- Designed and documented a 2-server Linux infrastructure (Rocky 9) for a 50-user company: web stack, file shares, backups, monitoring and security baseline.
- Built LVM-based storage (pv/vg/lv) with fstab persistence and a disk-full incident runbook.
- Automated user on/offboarding, health checks, log watching and backup rotation with Bash, cron and systemd timers; applied the baseline to both servers with Ansible.
- Implemented full + incremental backups (tar/rsync) to a secondary server and validated them with an automated restore drill.
- Hardened SSH (key-only, AllowGroups, fail2ban), enforced SELinux and firewalld, and wrote a scoring security audit script.

## Learn it from zero

[LEARN.md](LEARN.md) explains every topic from the start, in order, with the
commands to try. [INTERVIEW.md](INTERVIEW.md) has the questions interviewers
ask from this exact setup, with short answers.

## License

MIT. Company names, IPs and people in this repo are fictional lab material.
