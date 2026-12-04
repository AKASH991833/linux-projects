# Linux Projects: Production-Level Server Infrastructure and Administration

A production-style Linux System Administration lab built around a fictional company,
**ABC Technologies Pvt. Ltd.** (50 employees, 5 departments, 2 Linux servers, an
admin workstation and a client desktop). Every task is documented the way a real
company would want it: the problem, the exact commands, the config files, and a
screenshot captured from a real run.

![Linux](https://img.shields.io/badge/Linux-Rocky%209%20%2F%20RHEL%209%20%2F%20Ubuntu-blue)
![Scope](https://img.shields.io/badge/scope-sysadmin%20lab-2563eb)
![Phases](https://img.shields.io/badge/phases-8-orange)
![Scenarios](https://img.shields.io/badge/real%20scenarios-11-red)

## Start here

- **Watch a full service outage:** [service recovery, Ansible, failover and failback](29-Service-Recovery/).
- **Run a recovery drill:** `bash tests/backup-chain-smoke.sh` (no root; creates and cleans its own fixtures).
- **Inspect the evidence:** [distro results, environment details and raw logs](tests/README.md).
- **Run the full lab:** [two-VM setup](Documentation/lab-setup.md) and [operator runbook](21-Architecture/).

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
| [AWS-Test](AWS-Test/) | Historical AWS lab runs with raw captures; not required for the free regression |
| [RHEL-Test](RHEL-Test/) | Historical RHEL 9.8 VM runs with raw captures |
| [Distro-Test](Distro-Test/) | Historical eight-distro test matrix, including skips and container limitations |
| [tests](tests/) | Verified incremental-restore regression, current test matrix and evidence |
| [13-Ansible-Automation](13-Ansible-Automation/) | The whole baseline as Ansible roles (common, users, sshd, backup) - applied for real on RHEL 9.8, idempotent |
| 14-CIS-Hardening/ | CIS scan + hardening loop on RHEL 9.8 (v1.6) |
| 15-Monitoring/ | Prometheus + node_exporter + Grafana on RHEL 9.8 (v1.7) + Alertmanager rules and a real receiver, proven by breaking node_exporter (v1.16) |
| 16-Central-Logging/ | rsyslog collector + SSH tunnel + SELinux module (v1.8) |
| 17-High-Availability/ | HAProxy LB across both VMs + keepalived VIP (v1.9) |
| 18-Backup-DR/ | restic backup + offsite copy + DR drill + runbook (v1.10) |
| 19-Identity-FreeIPA/ | 389ds LDAP + SSSD cross-VM identity (v1.11) |
| 20-CI/ | GitHub Actions pipeline: shellcheck + ansible + evidence check (v1.12) |
| 21-Architecture/ | system diagram + master runbook (v1.13) |
| 22-Incident-Drills/ | 4 real break-fix drills + runbooks (v1.14) |
| 23-Database-Replication/ | MariaDB master (RHEL) -> replica (Ubuntu) over SSH tunnel, GTID, live write proof + nightly backup/restore (v1.17) |
| 24-DNS-DHCP/ | dnsmasq abc.local zone (both VMs) + ISC dhcpd real lease to a netns client, 3 live bugs fixed (v1.18) |
| 25-HTTPS-LetsEncrypt/ | real Let's Encrypt cert on the practice terminal, externally verified + renewal automation (v1.19) |
| 26-Safe-Patching/ | live security-only patching run, kernel initramfs bug found+fixed, reboot + health proof (v1.20) |
| 27-Terraform/ | terraform 1.17 live: validated free-tier AWS code + full local-provider workflow (v1.21) |
| 28-Containers/ | rootless podman full cycle on RHEL 9.8, SELinux-confined, 2 real gotchas documented (v1.22) |
| [29-Service-Recovery](29-Service-Recovery/) | Two-node HTTP + SQLite outage exercise with verified failover, reconciled failback and incident evidence |

| [Network-Diagrams](Network-Diagrams/) | Lab architecture diagram |
| [Screenshots](Screenshots/) | Index of every screenshot plus the raw text capture behind each one |
| [Documentation](Documentation/) | Lab setup guide (2 VMs on an 8 GB laptop) |

**[Resume and interview guide](RESUME.md)** links portfolio talking points to lab evidence.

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
