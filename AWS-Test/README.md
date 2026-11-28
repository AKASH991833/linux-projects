# AWS Test: the whole project, run live on a real AWS EC2 server

Date: 2026-11-28
Server: AWS EC2 `i-0c872bc8c57971e78` — t2.micro (free tier), 1 vCPU / 1 GB RAM,
8 GB gp3 disk, Ubuntu 26.04 LTS (ami-01a00762f46d584a1), region ap-south-1 (Mumbai).
Cost: Rs 0 — the instance is the free-tier practice server that already runs 24x7,
so the test run added no extra instance-hours.

Every script in this repo was cloned fresh from GitHub onto that server and
executed there. The raw, unedited output of each run is in
[raw/](raw/) — one text file per test, with the command, the exact EC2
instance ID and the capture time in the header.

## What ran and what happened

| # | Test | Script | Result | Raw output |
|---|------|--------|--------|------------|
| 0 | Environment check | `uname`, `lsb_release`, `df`, `free` | Ubuntu 26.04, kernel 7.0.0-1006-aws, 47% disk used | [txt](raw/00-environment.txt) |
| 1 | Fresh clone from GitHub | `git clone` | All 10 scripts present | [txt](raw/01-git-clone.txt) |
| 2 | Server health report | `sys-health.sh` | RESULT: OK, thresholds all green | [txt](raw/02-sys-health.txt) |
| 3 | Disk partitioning practice (no root) | `disk-image-practice.sh` | GPT table written, FAT + ext4 filesystems created | [txt](raw/03-disk-image-practice.txt) |
| 4 | Security audit | `security-audit.sh` (sudo) | Ran end to end, score 36/100 on a stock VM (shows the audit finds real gaps: PermitRootLogin, ufw inactive) | [txt](raw/04-security-audit.txt) |
| 5 | Employee onboarding | `user-onboard.sh rsharma "Rahul Sharma" it --sudo` | User + dept group created, first password forced to expire | [txt](raw/05-user-onboard.txt) |
| 6 | Employee offboarding | `user-offboard.sh rsharma` | Account locked, home archived to /backup/leaved-users, account removed | [txt](raw/06-user-offboard.txt) |
| 7 | Full backup | `backup.sh full` (sudo) | 2.3 MB archive of /etc /home /srv/company-data, integrity verified | [txt](raw/07-backup-full.txt) |
| 8 | Incremental backup | `backup.sh inc` (sudo) | 22 KB incremental (only the changed file), integrity verified | [txt](raw/08-backup-inc.txt) |
| 9 | Backup listing | `backup.sh list` | Full + incremental listed in /backup | [txt](raw/09-backup-list.txt) |
| 10 | Restore drill (DR test) | `restore-drill.sh` (sudo) | DRILL PASSED: archive extracted, files readable | [txt](raw/10-restore-drill.txt) |
| 11 | Log watch | `log-watch.sh 120` (sudo) | Found real errors in syslog/auth.log (SSM agent IAM denials, SSH scanner noise) | [txt](raw/11-log-watch.txt) |
| 12 | LVM setup | `lvm-setup.sh` (plan mode) | Syntax OK; prints the pvcreate plan. No second disk on t2.micro, so this stays a plan — same as the repo's lab-step policy | [txt](raw/12-lvm-syntax.txt) |

## Honest notes

- Test 3 first failed with "Disk quota exceeded" — not a script bug: `/tmp` on
  Ubuntu 26.04 is a 476 MB tmpfs and it was full. Re-ran with the image on the
  root filesystem (3.6 GB free) and it passed. The failure and the fix are
  noted in the raw file header.
- Test 6 ends with exit code 1 because the final `id rsharma` correctly reports
  the user no longer exists. The offboarding itself printed "Done".
- `rsync-backup.sh` needs the second server (Server-02) from the lab design, so
  it is not in this single-server run — same reason the repo marks two-server
  steps as lab steps.
- The security audit scoring 36/100 is the honest state of a fresh practice VM,
  and it doubles as a demo that the audit detects real misconfigurations.

## How to reproduce

```bash
# on any fresh Ubuntu/Rocky server
git clone https://github.com/AKASH991833/linux-projects.git
bash linux-projects/07-Automation-Monitoring/scripts/sys-health.sh
sudo bash linux-projects/05-Security/scripts/security-audit.sh
sudo bash linux-projects/06-Backup-Recovery/scripts/backup.sh full
sudo bash linux-projects/06-Backup-Recovery/scripts/restore-drill.sh
```
