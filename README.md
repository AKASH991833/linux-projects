![Linux Systems Portfolio by Akash Vishwakarma](portfolio/cover.svg)

<p align="center">
  <a href="#project-collection"><b>Projects</b></a> ⠀·⠀
  <a href="#lab-evidence"><b>Lab evidence</b></a> ⠀·⠀
  <a href="#repository-map"><b>28 modules</b></a> ⠀·⠀
  <a href="INTERVIEW.md"><b>Interview guide</b></a> ⠀·⠀
  <a href="RESUME.md"><b>Résumé</b></a>
</p>

# Linux infrastructure lab

How would you run a small office network and recover when a service fails? I built this lab for **ABC Technologies**, a fictional company with 50 employees across five departments. Two Linux servers, an admin workstation and a client desktop form the test network.

[![CI](https://github.com/AKASH991833/linux-projects/actions/workflows/ci.yml/badge.svg)](https://github.com/AKASH991833/linux-projects/actions/workflows/ci.yml)
![Sections](https://img.shields.io/badge/sections-28-orange)
![Distros](https://img.shields.io/badge/tested%20on-8%20distros-blue)
![Scenarios](https://img.shields.io/badge/real%20scenarios-11-red)
![Distro list](https://img.shields.io/badge/Rocky%20%7C%20Alma%20%7C%20CentOS%20Stream%20%7C%20RHEL%20%7C%20Ubuntu%20%7C%20Debian%20%7C%20Fedora%20%7C%20Amazon%20Linux-lightgrey)

## Lab evidence

| Monitoring | High availability | Incident response |
|---|---|---|
| [![Prometheus and Grafana](15-Monitoring/screenshots/prometheus-grafana-health.png)](15-Monitoring/) | [![HAProxy and VIP](17-High-Availability/screenshots/haproxy-roundrobin-vip.png)](17-High-Availability/) | [![Recovery exercises](22-Incident-Drills/screenshots/drills-evidence.png)](22-Incident-Drills/) |
| [Check service health →](15-Monitoring/) | [Trace traffic across servers →](17-High-Availability/) | [Review four drills →](22-Incident-Drills/) |

## Project collection

This repository contains the infrastructure lab. The tools and learning projects below have their own repositories.

### Operations

| Project | Focus | Explore |
|---|---|---|
| [**Linux Fleet Guardian**](https://github.com/AKASH991833/linux-fleet-guardian) | Audit multiple hosts over SSH, track configuration drift and verify backups with a restore drill. | [Code ↗](https://github.com/AKASH991833/linux-fleet-guardian) |
| [**Server Hardening**](https://github.com/AKASH991833/linux-server-hardening-monitoring) | Review 43 security checks, preview changes and roll back a hardening run with the hk CLI. | [Site ↗](https://akash991833.github.io/linux-server-hardening-monitoring/) |
| [**Sysadmin Automation**](https://github.com/AKASH991833/sysadmin-automation-toolkit) | Manage accounts, backups, log cleanup and scheduled maintenance with dry runs in sysops. | [Site ↗](https://akash991833.github.io/sysadmin-automation-toolkit/) |
| [**Server Monitoring**](https://github.com/AKASH991833/server-monitoring) | Track CPU, memory, disks, inodes and service health. Get threshold alerts and a daily HTML report. | [Code ↗](https://github.com/AKASH991833/server-monitoring) |
| [**Linux Log Analyzer**](https://github.com/AKASH991833/linux-log-analyzer) | Explore SSH failures, sudo activity and account changes on an hourly timeline in the browser. | [Site ↗](https://akash991833.github.io/linux-log-analyzer/) |
| [**Linux Dupe Audit**](https://github.com/AKASH991833/linux-dupe-audit) | Find identical files and visually similar images in local folders. Review matches before removing copies. | [Code ↗](https://github.com/AKASH991833/linux-dupe-audit) |

### Learning

| Project | Focus | Explore |
|---|---|---|
| [**LinuxReady**](https://github.com/AKASH991833/linuxready) | Practise interview scenarios and quizzes with English answers and optional Hinglish guidance. | [Site ↗](https://akash991833.github.io/linuxready/) |
| [**LinuxLab Terminal**](https://github.com/AKASH991833/linuxlab-terminal) | Boot Debian 12 inside the browser and practise administration in a real Linux shell. | [Site ↗](https://akash991833.github.io/linuxlab-terminal/) |
| [**Linux App**](https://github.com/AKASH991833/linux-app) | Study offline on Android with chapter guides, quizzes and interview questions. | [Code ↗](https://github.com/AKASH991833/linux-app) |
| [**Linux Command Quiz**](https://github.com/AKASH991833/linux-command-quiz) | Practise 322 commands across 14 categories with flashcards, timed exams and typing drills. | [Site ↗](https://akash991833.github.io/linux-command-quiz/) |
| [**CommandDeck**](https://github.com/AKASH991833/commanddeck) | Look up command flags and practical examples by topic. Bookmark useful entries for later. | [Site ↗](https://akash991833.github.io/commanddeck/) |

## Lab guide

| If you want to see... | Open |
|---|---|
| Interview-ready bullets, every claim linked to evidence | [RESUME.md](RESUME.md) |
| Proof it runs on 8 distros (raw output, 11 test blocks each) | [Distro-Test](Distro-Test/) |
| Everything tested live on real RHEL 9.8 and Ubuntu | [RHEL-Test](RHEL-Test/) and [AWS-Test](AWS-Test/) |
| Questions an interviewer asks from this exact setup | [INTERVIEW.md](INTERVIEW.md) |
| Learn each topic from zero | [LEARN.md](LEARN.md) |
| The CI pipeline (ShellCheck, Ansible syntax, evidence check) | [20-CI](20-CI/) |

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
| [AWS-Test](AWS-Test/) | The whole project tested live on a real AWS EC2 server (free tier), raw outputs included |
| [RHEL-Test](RHEL-Test/) | The whole project tested live on real Red Hat Enterprise Linux 9.8, raw outputs included |
| [Distro-Test](Distro-Test/) | The scripts run across 8 distros (Rocky, Alma, CentOS Stream, RHEL UBI, Ubuntu, Debian, Fedora, Amazon Linux), raw outputs included |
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

# On a real server (root):
sudo bash 06-Backup-Recovery/scripts/backup.sh full
sudo bash 06-Backup-Recovery/scripts/restore-drill.sh       # prove the backup restores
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
