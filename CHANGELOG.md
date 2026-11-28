# Changelog

## v1.3.0 - 2026-11-28

- Second live AWS test batch (same EC2 free-tier server): Apache vhosts really
  served (incl. the IP ACL returning 403), nginx proxy config validated with
  nginx -t, NFS exported and mounted, Samba config loaded by testparm,
  logrotate/rsyslog configs validated, abc-backup systemd timer enabled and
  fired for real, rsync snapshots over SSH (Server-02 simulated on localhost),
  fail2ban jail config test, and the full Docker compose stack up + queried +
  down. Raw outputs in `AWS-Test/raw/` (files 13-22).
- Fixes found BY this testing:
  - apache-vhosts.conf: Apache rejects the inline comment after `Require ip`
    (moved to its own line). Found by a real AH00526 syntax error.
  - docker-compose.yml: removed obsolete top-level `version:` key.
  - smb.conf: explicit `netbios name = ABCSERVER01` (silences the >15-char
    hostname warning on cloud VMs).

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
