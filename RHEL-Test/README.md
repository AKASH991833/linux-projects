# RHEL Test: the whole project, run live on real Red Hat Enterprise Linux 9.8

Date: 2026-11-28
Server: AWS EC2 `i-0eb6a7967b6126df9` — t2.micro (free tier eligible), 1 vCPU /
761 MB RAM, 8.8 GB disk, **Red Hat Enterprise Linux 9.8 (Plow)**,
kernel 5.14.0-687.10.1.el9_8, SELinux **Enforcing**, region ap-south-1 (Mumbai).
Cost: Rs 0 — the instance is the free-tier RHEL practice VM (kept stopped when
not in use); it was started for this test run and stopped again afterwards.

Every script and config in this repo was cloned fresh from GitHub onto that
server and executed there. Raw, unedited output of each run is in
[raw/](raw/) — one text file per test, with the command, the exact EC2
instance ID and the capture time in the header.

## What ran and what happened

| # | Test | Result | Raw output |
|---|------|--------|------------|
| 0 | Environment check | RHEL 9.8 (Plow), SELinux Enforcing, 50% disk used | [txt](raw/00-environment.txt) |
| 1 | Fresh clone from GitHub | v1.3.0, all 11 scripts present | [txt](raw/01-git-clone.txt) |
| 2 | `run-all-tests.sh` | All 9 suite tests ran end to end | [txt](raw/02-run-all-console.txt) |
| 3 | Server health report | RESULT: OK | [txt](raw/03-sys-health.txt) |
| 4 | Disk partitioning practice | GPT written, FAT + ext4 filesystems created on a 512M image | [txt](raw/04-disk-image.txt) |
| 5 | Security audit | Ran end to end, score 45/100 on a stock VM — found real gaps (PermitRootLogin, 159 pending security updates) and confirmed SELinux Enforcing | [txt](raw/05-security-audit.txt) |
| 6 | Employee onboarding | User + dept group created, password forced to expire | [txt](raw/06-user-onboard.txt) |
| 7 | Employee offboarding | Account locked, home archived, removed | [txt](raw/07-user-offboard.txt) |
| 8 | Full backup | 7.1 MB archive of /etc + /home, integrity verified | [txt](raw/08-backup-full.txt) |
| 9 | Incremental backup | Small incremental, integrity verified | [txt](raw/09-backup-inc.txt) |
| 10 | Restore drill (DR test) | DRILL PASSED | [txt](raw/10-restore-drill.txt) |
| 11 | Log watch | Read journal + /var/log/messages + /var/log/secure; caught real internet scanner noise in nginx logs | [txt](raw/11-log-watch.txt) |
| 12 | dnf / patch management | repolist, check-update, `updateinfo list security`, history — all real | [txt](raw/12-dnf-patch.txt) |
| 13 | firewalld | **Finding:** the AWS RHEL 9.8 AMI ships without firewalld. Installed it, allowed ssh/http/https, add/remove port demo, practice terminal verified still reachable | [txt](raw/13-firewalld.txt) |
| 14 | SELinux | sestatus (Enforcing), file contexts, and a real `chcon` + `restorecon` relabel demo | [txt](raw/14-selinux.txt) |
| 15 | LVM | **Finding:** the AMI also ships without lvm2. Installed it; repo script plan-mode OK; then a real build on a 1G loop disk: pvcreate, vg_data, lv_shared (300M) + lv_backup (400M), XFS, mounted, blkid/fstab lines | [txt](raw/15-lvm-loop.txt) |
| 16 | Ansible baseline | Run 1 **failed on a real repo bug**: `templates/sshd_config.j2` was missing from the repo. Fixed (template added), run 3 green: packages, firewalld, hardened sshd (validated by `sshd -t`, restarted, fresh login still works), SELinux enforcing, backup cron installed | [run1](raw/16-ansible-run1.txt), [run2](raw/16b-ansible-run2-after-epel.txt), [run3 fixed](raw/16c-ansible-run3-fixed.txt) |
| 17 | Apache vhosts (httpd) | **Found by testing:** httpd's default `Listen 80` clashed with the VM's nginx (AH00072), and RHEL's SELinux policy did not include test port 8080 (`semanage port` fix). Retest: public vhost 200, internal portal correctly 403 from outside its subnet | [first run](raw/17-httpd-vhosts.txt), [fixed](raw/17b-httpd-vhosts-fixed.txt) |
| 18 | Nginx reverse proxy | Repo proxy config passes `nginx -t` and really served: HTTP 301 to HTTPS, TLS termination to httpd :8080, repo security headers present. Standalone test instance on ports 8081/8443 — the live nginx was not touched | [txt](raw/18-nginx-proxy.txt) |
| 19 | NFS export | /srv/company-data exported (single-VM adaptation of the lab exports file), really mounted and read | [txt](raw/19-nfs.txt) |
| 20 | Samba config | `testparm` loads the repo smb.conf cleanly (the v1.3.0 netbios fix holds on RHEL) | [txt](raw/20-samba.txt) |
| 21 | fail2ban jail | Repo jail passes `fail2ban-client -t`; service started, ping/pong, sshd jail status real; nothing banned, stopped after | [txt](raw/21-fail2ban.txt) |
| 22 | logrotate + rsyslog | **Found by testing:** logrotate refuses config files not owned by root ("file owner is wrong") — root-owned copy validates all three log patterns; `rsyslogd -N1` validates the repo forwarding config | [first run](raw/22-logrotate-rsyslog.txt), [fixed](raw/22b-logrotate-rsyslog-fixed.txt) |
| 23 | systemd timer | `abc-backup.timer` enabled, listed (next run 01:00), forced once: real 1.3 MB incremental backup written by the unit | [txt](raw/23-systemd-timer.txt) |
| 24 | rsync snapshots (2-server sim) | **Found by testing, two layers:** environment needed host-key prep (24), then a real script limitation — rsync cannot create a missing DEST_ROOT (24c). **Repo fixed with `--mkpath`** and retested: run 1 full copy, run 2 transfers only the changed file, snapshot pruning works (24d) | [fail 1](raw/24-rsync-two-server-sim.txt), [fail 2](raw/24c-rsync-two-server-sim-fixed.txt), [fixed](raw/24d-rsync-two-server-sim-fixed.txt) |
| 25 | Container stack on podman | The repo compose stack's images (`nginx:stable`, `mariadb:11`) run on RHEL-native **podman**: site served on 8082, MariaDB answered `select 1`, then removed | [txt](raw/25-podman-stack.txt) |
| 26 | Cleanup + final state | Test LVM torn down, test services stopped; firewalld/nginx/sshd active, SELinux Enforcing, practice terminal still serving | [txt](raw/26-cleanup-state.txt) |

## Real fixes this test produced

1. **Ansible baseline was unrunnable as shipped** — it references
   `templates/sshd_config.j2`, which did not exist in the repo. The template
   (the hardened config from `05-Security/configs/sshd_config`) is now shipped
   at `07-Automation-Monitoring/ansible/templates/sshd_config.j2`, and the
   playbook runs green on real RHEL 9.
2. **`rsync-backup.sh` failed against a fresh target** — rsync will not create
   a missing destination root. Added `--mkpath` (rsync >= 3.2.3, which covers
   RHEL 9 / Rocky 9 / Ubuntu 22.04+).
3. **`user-onboard.sh` crashed on systems without sudo** (minimal containers):
   it wrote to `/etc/sudoers.d/` unconditionally. Now it checks sudo exists
   first and skips the grant with a clear message.

## Honest notes

- The AWS RHEL 9.8 AMI ships **without firewalld and without lvm2**; both were
  installed from the standard RHEL repos during the test. The repo's lab docs
  assume a full Rocky/RHEL install, where both are present.
- httpd was tested on port 8080 because the VM's own nginx owns 80/443. RHEL's
  SELinux policy did not include 8080 in `http_port_t` (it was
  `http_cache_port_t`); the semanage fix is captured in test 17b. This is real
  RHEL behaviour worth knowing, not a repo bug.
- The rsync two-server test simulates Server-02 on localhost (single free-tier
  VM), same as the AWS-Test run — honestly labeled in the capture.
- The podman run uses the same image tags as `docker-compose.yml`; Docker
  itself is not shipped by RHEL, so the RHEL-native engine (podman) was used.
- The VM was stopped again after the run (it is kept stopped to stay inside
  the free tier's shared 750 instance-hours/month).
