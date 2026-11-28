# Changelog

## v1.2.1 - 2026-11-28

- disk-image-practice.sh: free-space guard. The script now checks the target
  directory first and explains what to do when it is too small - on Ubuntu,
  /tmp is a small tmpfs, which is exactly how this failed during the live AWS
  test. Found by testing, fixed, retested on the same server.
- run-all-tests.sh: one command runs every testable script and saves raw
  outputs to ./test-output/.

## v1.2.0 - 2026-11-28

- AWS test: every script cloned fresh onto a real AWS EC2 server (t2.micro free
  tier, Ubuntu 26.04, ap-south-1) and executed there. 13 raw run captures with
  instance ID in each header, plus a summary table, in `AWS-Test/`. Backup,
  restore drill, security audit, user on/offboarding, health report, disk
  partitioning and log watch all ran for real on the cloud server.

## v1.1.0 - 2026-11-28

- Two more real screenshots from a live AlmaLinux 9.3 (RHEL-9 family)
  session: firewalld rule add/remove + SELinux Enforcing, and the
  useradd/chage/userdel flow. RHEL-family evidence is no longer text-only.

## v1.0.0 - 2026-11-28

First release: the full ABC Technologies production lab.

- 8 phases across 12 folders: installation, network, storage/LVM, services,
  security, backup/recovery, automation/monitoring, real scenarios, logs,
  patching, runbooks, Docker basics
- 11 production tickets with root cause, fix and prevention
- Scripts: backup, rsync snapshots, restore drill, user on/offboarding,
  health check, log watch, security audit, LVM and disk-image practice
- Configs: sshd, fail2ban, logrotate, rsyslog, Apache vhosts, Nginx proxy,
  Samba, NFS exports, cron + systemd timer
- 9 screenshots captured from real runs, with raw text captures in
  Screenshots/raw/
- Network diagram, lab setup guide, LEARN.md and INTERVIEW.md
