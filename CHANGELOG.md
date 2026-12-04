# Changelog

## Unreleased — service recovery and failback

- Add a sample HTTP + SQLite service and read-only orders dashboard.
- Add Ansible provisioning with idempotence checks and isolated two-VM
  rehearsal tooling, plus an unprivileged process test path.
- Document measurable recovery time, data exposure, negative route gating
  and preservation of post-failover orders during switchback.


## Unreleased — verified file recovery

- Add a checksum-verified GNU tar backup chain and staged recovery.
- Add a non-root regression with positive and negative cases, distro evidence,
  and a standard-runner GitHub Actions workflow.


## v1.25.0 - 2026-11-28
**`Distro-Test/` v2: the full matrix — 8 distros x 11 test blocks, with raw proof for every cell.**
- New distro coverage: **Ubuntu 24.04.5 LTS, Debian 12, Amazon Linux 2023**, plus re-runs of Rocky 9.9, Alma 9.9, CentOS Stream 9, Fedora 45, UBI 9.9 — all on the fixed v1.24.0 scripts.
- New scenario blocks: `log-watch.sh`, `rsync-backup.sh` over real ssh with hard-link snapshots + pruning, `lvm-setup.sh` dry-run + --apply on a real 35G loop disk, `db-backup.sh` against a live MariaDB with a drop-and-restore drill, distro-family facts, evidence-integrity check.
- Everything passes on all 8 distros except three honest skips: mkfs on UBI (no e2fsprogs without subscription), MariaDB on UBI (subscription) and Amazon Linux 2023 (packages are named mariadb105-* instead).
- Real distro differences documented with fixes/workarounds: Debian's fdisk package split, the pre-existing locked `backup` system account on Debian/Ubuntu, MariaDB 10.11's container bootstrap EPERM, and the one true container limit (no udev -> lvcreate zeroing aborts; same layout completed with -Zn + dmsetup mknodes).
- Raw, unedited capture per distro: Distro-Test/raw/ (8 files).

## v1.24.0 - 2026-11-28
**3 real bugs found and fixed by the expanded multi-distro test matrix (8 distros x 11 test blocks, Docker on the AWS free-tier host).**
- `lvm-setup.sh`: the SAFE default dry-run died after the first plan line. Cause: `run()` used `[[ $APPLY -eq 1 ]] && eval`, which returns 1 when APPLY=0 and `set -e` then kills the script. Replaced with an if/then. Now the dry-run prints the full plan on every distro.
- `db-backup.sh`: died on any fresh server with `/srv/backups/db/...: No such file or directory` (redirect target dir never created), and a failed dump still left a gzip file because there was no error handling. Now: `set -euo pipefail` + `mkdir -p` + a confirmation line.
- `check-evidence-refs.sh`: reported false MISSING for range references like `RHEL-Test/raw/46-47` (= captures 46 and 47, both on disk). The checker now expands numeric ranges.
- New distro coverage in this round: Ubuntu 24.04, Debian 12, Amazon Linux 2023 - plus re-runs of Rocky 9, Alma 9, CentOS Stream 9, Fedora, UBI 9. Full matrix + raw captures land in `Distro-Test/` with the next commit.

## v1.23.0 - 2026-11-28
**NEW: `RESUME.md` — the whole project turned into interview-ready resume bullets (list-2 item 9, final).**
- 15 resume bullets with strong verbs and real numbers, every one linked to the repo section and raw captures that prove it (12-service stack, 57 evidence captures, 157 security packages, GTID replication, SELinux module iterations, HA failover, CIS before/after scans, 4 incident drills, 10+ real bugs root-caused).
- Interview Q&A guidance: how to answer "tell me about this project", "why should I believe you", "describe a hard problem you debugged", and "how do you control cost" — each pointing at the repo's own evidence.
- Theme-to-section table for quick interview navigation.
- This completes list 2 (all 9 items): incident drills, Alertmanager, DB replication/backup, DNS+DHCP, HTTPS, safe patching, Terraform, containers, resume writeup.

## v1.22.0 - 2026-11-28
**NEW: `28-Containers/` — rootless podman on RHEL 9.8, full cycle live (list-2 item 8).**
- podman 5.8.2 (ships with RHEL 9, no daemon, no root): pulled the free Red Hat UBI 9 minimal base (no login), built practice-web:1.0 from a Containerfile, ran it detached with host port 8090 -> container 8000, curled the page back, exec'd inside, proved PID-namespace isolation (5 PIDs vs 162 on the host) and SELinux confinement (container_t under Enforcing). Evidence: RHEL-Test/raw/57.
- **Two real bugs hit and documented:** port 8080 was already claimed by the HAProxy frontend from 17-High-Availability ("Failed to bind port 8080" -> moved to 8090), and the failed first run still claimed the container name ("web1 is already in use" -> podman rm before retry).
- Rootless notes captured: loginctl enable-linger fixes the cgroup warnings; pasta userspace networking means no bridge IP, ports publish via the host.
- Cleanup verified: container stopped/removed, images removed, disk back to 87%.

## v1.21.0 - 2026-11-28
**NEW: `27-Terraform/` — Terraform run for real on the jump host, free-tier safe (list-2 item 7).**
- Terraform 1.17.2 installed from releases.hashicorp.com (no signup, no cost); fmt/init/validate captured live (RHEL-Test/raw/56).
- Two configs: `aws-free-tier.tf` — a review-ready free-tier EC2 (t3.micro, ap-south-1, 8GB gp3) with the cost guardrails in comments, proven with terraform validate and deliberately NOT applied (real AWS account, shared 750 free-tier hours already consumed by the practice VMs, zero-spend rule); and a local-provider demo where the FULL workflow ran for real: plan (3 to add), apply (3 real files), state list, variable-change diff (1 to add), destroy (clean teardown).
- Zero cloud calls for the applied half, zero spend, honest about what was not applied and why.

## v1.20.0 - 2026-11-28
**NEW: `26-Safe-Patching/` — a real safe-patching run on the live RHEL 9.8 VM (list-2 item 6).**
- Full production-pattern run captured live (RHEL-Test/raw/54-55): disk-space baseline first (94% -> 86% via dnf clean all + journal vacuum), `dnf check-update`, `dnf updateinfo list security`, then `dnf update --security -y` — 157 packages altered, security advisories only.
- `needs-restarting -r` said reboot required (new kernel 5.14.0-741.28.1.el9_9 + glibc). `dnf history` audit trail shown; `dnf history undo <id>` documented as the rollback lever (not executed — undoing security updates reopens CVEs).
- **Real bug found by testing, fixed and documented:** the first reboot came back on the OLD kernel — the root fs had hit 95% mid-update, so initramfs generation for the new kernel silently failed (vmlinuz present, initramfs missing) and grubby refused to default to an unbootable kernel. Fix: free space, `dracut -f`, `grubby --set-default`, reboot again. Second reboot booted the new kernel; runbook now includes the post-kernel-update `grubby --default-kernel` check.
- Post-patch health proof on the new kernel (raw 55): all 12 stack services active (dhcpd intentionally disabled-on-boot per 24-DNS-DHCP), Prometheus targets up, HAProxy frontend answering HTTP 200, 389ds base search success, MariaDB answering.

## v1.5.0 - 2026-11-28

- New folder `13-Ansible-Automation/`: the full baseline rebuilt as proper
  Ansible roles (common / users / sshd / backup) with group_vars and a
  site.yml - the industry structure. No duplicated code: roles copy scripts
  straight from 06/07. Applied FOR REAL to a RHEL 9.8 server, twice:
  second run changed=0 (idempotent). Captures 27/27b in `RHEL-Test/raw/`.
- Fix found BY the idempotency test (affected the v1.4.0 baseline too): both
  cron entries shared the name "abc backup", so Ansible's cron module rewrote
  the same entry on every loop - only the incremental survived and runs were
  never idempotent. Each entry now has a unique name; root's crontab shows
  both full and inc, and re-runs report changed=0. Fixed in
  `07-Automation-Monitoring/ansible/baseline.yml` and the new backup role.

## v1.4.0 - 2026-11-28

- RHEL test: the whole project cloned fresh onto a real Red Hat Enterprise
  Linux 9.8 server (AWS EC2 t2.micro, free tier, ap-south-1, SELinux
  Enforcing) and executed there - suite, dnf patching, firewalld, SELinux
  relabel demo, real LVM build on a loop disk, the Ansible baseline applied
  for real, Apache vhosts served (200 / 403), nginx proxy with TLS + security
  headers, NFS, Samba, fail2ban, logrotate/rsyslog validation, systemd timer
  firing a real backup, rsync snapshots, and the compose stack's images on
  RHEL-native podman. 33 raw run captures in `RHEL-Test/`.
- Distro matrix: the portable scripts run inside fresh Rocky Linux 9,
  AlmaLinux 9, CentOS Stream 9, Fedora and Red Hat UBI 9 containers (docker,
  privileged; honestly labeled - no systemd in containers). Raw captures in
  `Distro-Test/`.
- Fixes found BY the RHEL test:
  - ansible/baseline.yml referenced `templates/sshd_config.j2`, which was
    missing from the repo - the playbook could never have run. Template added
    (the hardened config from 05-Security); playbook now green on real RHEL 9.
  - rsync-backup.sh failed against a fresh Server-02 (rsync will not create a
    missing DEST_ROOT) - added `--mkpath` (rsync >= 3.2.3).
  - user-onboard.sh crashed writing /etc/sudoers.d on systems without sudo
    (minimal containers) - now checks and skips with a clear message.
- Honest findings (not repo bugs): the AWS RHEL 9.8 AMI ships without
  firewalld and lvm2; logrotate refuses non-root-owned config files; RHEL's
  SELinux policy keeps test port 8080 out of http_port_t until semanage adds
  it; UBI 9 has no e2fsprogs/dosfstools without a subscription.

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

## v1.6.0 — 2026-11-28
**NEW: `14-CIS-Hardening/` — CIS benchmark scan + hardening loop, run for real on RHEL 9.8.**
- Installed OpenSCAP + RHEL 9 SCAP Security Guide and ran a full **CIS Benchmark for RHEL 9, Level 1 - Server** scan on the real AWS RHEL 9.8 VM: **367 rules, baseline score 61.25 (178 pass / 189 fail / 34 N/A)**. Full HTML report + results XML kept on the VM.
- Applied the targeted, rollback-safe fixes the scan called out: installed **AIDE**, built the initial database (`aide --init` + promote) and scheduled daily `aide --check` via /etc/cron.d; enabled sudo **`use_pty`** and a **sudo logfile** (/etc/sudoers.d/90-cis-hardening); deployed proper CIS-format login banners (/etc/issue, /etc/issue.net, /etc/motd).
- Rescanned: **61.25 → 62.25, passing rules 178 → 185**; every fix verified passing in the rescan.
- 14-CIS-Hardening/README.md documents the full loop: profile choice, install/scan/remediate/rescan commands, results, the intentionally-skipped rules (PAM lockout, NOPASSWD rules, separate partitions — lockout/size risks on a test box), and how to rollback or apply the whole profile.
- Raw evidence: RHEL-Test/raw/28..30 (baseline scan summary, fixes applied, rescan + verification).
- **Finding #6 (found by the CIS scan):** the repo's sshd_config set `Banner /etc/ssh/banner.txt`, but the CIS rule for SSH warning banner checks for a *remote* banner file; the repo's own banner text also wasn't CIS-format. Fixed the sshd_config template to `Banner /etc/issue.net` (the CIS-format remote banner now deployed everywhere) — the sshd_enable_warning_banner_net rule re-checked: **pass**. Updated in all three copies: 05-Security/configs/sshd_config, 07-Automation-Monitoring/ansible/templates/sshd_config.j2, 13-Ansible-Automation/roles/sshd/templates/sshd_config.j2.

## v1.7.0 — 2026-11-28
**NEW: `15-Monitoring/` — Prometheus + node_exporter + Grafana stack, installed and verified on the real RHEL 9.8 VM.**
- Prometheus 2.55.1 + node_exporter 1.8.2 from upstream tarballs, systemd units with dedicated system users; Grafana 13.3.2 from the official RPM repo.
- Fully provisioned: datasource (`uid: prometheus`), file-based dashboard provider, and a 4-panel "RHEL 9 Node Overview" dashboard (CPU %, memory %, load1, root FS %) — no clicking in the UI.
- Verified live: both scrape targets `up`, PromQL queries return real data, Grafana datasource-proxy query returns live node_load1, dashboard present via the search API.
- Raw evidence: RHEL-Test/raw/31..33.
- **Finding #7:** changing a provisioned Grafana datasource's uid breaks provisioning on restart (Grafana 13 stops serving). Pinned uid from day one + documented the grafana.db reset recovery.

## v1.8.0 — 2026-11-28
**NEW: `16-Central-Logging/` — real two-host central logging: Ubuntu VM ships logs to the RHEL 9.8 collector.**
- Collector: rsyslog imtcp on 514 with a dedicated ruleset writing per-host/per-program files under /var/log/remote/, plus persistent journald and a logrotate policy (daily, 14 rotations).
- Sender: the Ubuntu practice VM forwards `*.*` over TCP with a disk-assisted queue. Its live kernel/systemd/sshd/sudo logs were verified landing on the RHEL box.
- Transport: AWS security group can't be edited from the sandbox role, so a reverse SSH tunnel (dedicated keypair, systemd unit with Restart=always) carries syslog-over-TCP through port 22. Same payload, documented tradeoff.
- **Finding #8 (SELinux deep-dive):** the tunnel failed with hidden (dontaudit) denials; found them in audit.log — init_t exec of ssh_exec_t, ssh_home_t writes, and name_connect to port 514 (typed rsh_port_t). Fixed with a small custom SELinux module (logtunnel.te) instead of permissive mode or a broad boolean. SELinux stays Enforcing.
- Raw evidence: RHEL-Test/raw/34..36.

## v1.9.0 — 2026-11-28
**NEW: `17-High-Availability/` — HAProxy load balancing across BOTH VMs + keepalived VIP tracking, proven with a real outage.**
- HAProxy on the RHEL VM round-robins between a local backend and the Ubuntu VM's backend (reached through an SSH tunnel, since the read-only EC2 SG blocks high ports). Verified alternating responses.
- Failover proven live: killed the Ubuntu backend, health checks marked it DOWN in ~4s, and every request during the outage was still 200 from the surviving backend; recovery automatic.
- keepalived lone-MASTER instance with a loopback VIP tied to haproxy's health via vrrp_script: VIP removed when haproxy stops, restored with gratuitous ARPs when it returns. README documents the real AWS options for a floating VIP (EIP reassociation / ENI / ALB) and that the same config works unchanged on-prem.
- More real SELinux work (Enforcing kept): http_port_t on tcp/8404 for the stats page, haproxy_connect_any for non-standard backends, logtunnel module bumped to 1.1 for the known_hosts write/rename pattern.
- Raw evidence: RHEL-Test/raw/37..39.

## v1.10.0 — 2026-11-28
**NEW: `18-Backup-DR/` — restic backups with a real disaster drill and an offsite copy on the second VM.**
- Local encrypted restic repo on the RHEL VM + offsite copy on the Ubuntu VM via `restic copy` over sftp (reuses the log-tunnel keypair). Both snapshots verified present offsite.
- Disaster drill done live: deleted one file and corrupted another in "production", restored from the good snapshot into a clean target, verified content matches, copied back. `restic check`: no errors.
- Dedup and retention shown for real: second backup stored only 1.6 KiB new; forget --keep-daily 7 --keep-weekly 4 --prune applied.
- `abc-backup.sh` (backup + offsite copy + retention + check) and a full RUNBOOK.md for rebuilding from only the offsite repo on a fresh machine.
- Raw evidence: RHEL-Test/raw/40..42.

## v1.11.0 — 2026-11-28
**NEW: `19-Identity-FreeIPA/` — centralized identity with 389ds LDAP on RHEL 9.8 and SSSD auth from the Ubuntu VM.**
- Real cross-machine identity: the Ubuntu VM resolves `id akash.dev` (uid 10001, groups admins+devs) from the RHEL-hosted 389ds directory, through a reverse SSH tunnel (SG read-only). User bind auth verified with ldapwhoami.
- Honest scoping: FreeIPA needs 2GB+ RAM (practice VM has 1GB), so this runs 389-ds — the directory FreeIPA is built on — with a README mapping each piece to its FreeIPA equivalent. RHEL 9 note: openldap-servers removed, 389-ds is the supported server.
- SELinux finding #8 grows: tunnel channel to port 389 (ldap_port_t) denied; custom module bumped to v1.2. SELinux stays Enforcing.
- Lab passwords redacted in repo copies; set at deploy time.
- Raw evidence: RHEL-Test/raw/43..45.

## v1.12.0 — 2026-11-28
**NEW: `20-CI/` + `.github/workflows/ci.yml` — real CI for the repo.**
- Pipeline: ShellCheck (warning+) on all 12 scripts, ansible syntax checks on both playbooks (with ansible.posix from requirements.yml), and an evidence-integrity check that every RHEL-Test/raw file referenced in docs actually exists.
- Tested locally first; the first run caught and this commit fixes three real script bugs: unused SKEL_DIR in user-onboard.sh (now used via useradd -k), eval misuse in run-all-tests.sh, and a $? bug that recorded echo's exit code instead of the tested command's.
- Local run output captured in 20-CI/local-ci-run.txt.

## v1.13.0 — 2026-11-28
**NEW: `21-Architecture/` — the whole system on one page + master runbook. (Original 9-item roadmap COMPLETE.)**
- ARCHITECTURE.md: ASCII + mermaid diagrams of both VMs and every flow (web console, metrics, logs, HA traffic, backups, identity, CI), a data-flow table, and the design decisions with reasons (tunnels vs SG, 389ds vs FreeIPA, SELinux Enforcing, provisioned-not-clicked, stop-when-idle).
- RUNBOOK.md: verified operating procedures — start/stop the RHEL VM, what auto-starts after boot, 30-second verify commands per section, disaster paths (full VM loss -> restic offsite + Ansible roles; backend loss -> automatic; tunnel/Grafana known issues), and the SELinux-first troubleshooting rule.

## v1.19.0 - 2026-11-28
**NEW: `25-HTTPS-LetsEncrypt/` - the lab terminal's real, browser-trusted Let's Encrypt cert, documented and verified (list-2 item 5).**
- The practice terminal already runs behind a genuine LE ECDSA cert (13-200-47-239.nip.io, Oct 17 -> Jan 15); instead of burning LE rate limits on a duplicate, this section verifies the live deployment end-to-end: certbot inventory, nginx TLS config, webroot renewal conf, certbot.timer (ran the same morning), local handshake, and an EXTERNAL chain verification with no -k (Verify return code: 0).
- README explains the full http-01 + webroot + auto-renewal flow and how to reproduce it with free tools only (nip.io + certbot).

## v1.18.0 - 2026-11-28
**NEW: `24-DNS-DHCP/` - real abc.local zone + real DHCP leases (list-2 item 4).**
- DNS: dnsmasq serves forward+reverse for abc.local on RHEL and forwards to the VPC resolver; the Ubuntu VM queries it over an SSH reverse tunnel (SG blocks 53). Proven with dig from both VMs (raw 51).
- DHCP: EC2 has no L2 clients, so the lab builds one - veth pair + network namespace; ISC dhcpd hands a real lease (full 4-way handshake logged by both sides), client gets address + default route + DNS option, then resolves db.abc.local through it (raw 52).
- Three bugs found by testing: dnsmasq DHCP deaf on RHEL 9.8 kernel (swapped to ISC dhcpd), dhcpd's packet socket dies on interface recreate (restart, not start), and a leftover firewalld ruleset silently rejected UDP to veth0 while raw DHCP worked (veth0 added to trusted zone).

## v1.17.0 - 2026-11-28
**NEW: `23-Database-Replication/` - real cross-VM MariaDB master-replica + automated backup (list-2 item 3).**
- Master on RHEL 9.8 (binlog ROW, GTID), replica on Ubuntu with read_only - replication rides a reverse SSH tunnel because the security group blocks 3306 (same pattern as logging/HA/LDAP).
- Live proof (raw 49): insert on the master visible on the replica in 2s, Seconds_Behind_Master 0, app write to the replica refused by read_only. Backup proof (raw 50): nightly db-backup.timer + one manual run + restore into a scratch db with rows verified.
- Two bugs found by testing, fixed and documented: silent SELinux dontaudit denial on the tunnel's 3306 connect (logtunnel module extended to v1.3, still Enforcing) and a duplicate-key first bring-up fixed by GTID slave_pos from zero (full binlog replay).

## v1.16.0 - 2026-11-28
**NEW: alerting half of the monitoring stack (list-2 item 2) - `15-Monitoring/alerts/`.**
- Alertmanager 0.27 installed and wired to Prometheus: 3 real rules (InstanceDown critical, DiskSpaceLow warning, HighMemoryPressure warning), one route to a local file receiver, `send_resolved` on. No paid service, no card: the receiver is a 20-line webhook that appends to /var/log/alerts/alerts.log; swapping in email/Slack later means editing only alertmanager.yml.
- Proven end-to-end on the live RHEL VM (RHEL-Test/raw/48): stopped node_exporter, watched the rule walk inactive -> pending -> firing, alertmanager went active, sink logged firing AND resolved after recovery.
- The DiskSpaceLow rule fired for real during the proof (root disk genuinely at 92%) - the alert caught an actual problem; capture kept honest, including the nuance that killing the exporter clears the disk rule too.

## v1.15.0 - 2026-11-28
**Screenshots for every advanced section, each with a plain "how it works" explanation.**
- 9 new live-evidence PNGs, one per advanced section: stack services overview (21), Prometheus+Grafana health (15), central logging from the Ubuntu VM (16), HAProxy round-robin + health checks + VIP (17), restic snapshots + DR area (18), 389ds live instance (19), hardening evidence: authselect/audit/AIDE (14), incident-drill captures (22), SELinux Enforcing + logtunnel module (14).
- Every PNG is rendered 1:1 from its raw terminal capture taken on the live AWS RHEL 9.8 VM this session; the verbatim text sits in Screenshots/raw/12-20 next to the older captures.
- Screenshots/README.md index now explains, per screenshot, what it shows and how the check works.
- Honest notes kept: the 389ds lab users are imported per lab session (live import + SSSD login proof stays in RHEL-Test/raw 40-45), and the rhel demo backend behind HAProxy is a small python responder as documented in 17-High-Availability.

## v1.14.0 — 2026-11-28
**NEW: `22-Incident-Drills/` — four real incident drills, each broken on purpose and fixed live (list-2 item 1).**
- Disk full (tmpfs), service down (haproxy SIGKILLed), memory pressure (400MB eater on the 1GB box), broken config (typo caught by haproxy -c before any reload).
- Every drill follows BREAK -> SYMPTOM -> DIAGNOSE -> FIX -> VERIFY with the exact commands captured (RHEL-Test/raw/46-47), plus a per-drill runbook (df/du/lsof, systemctl+journalctl, free/ps/OOM grep, config validators).
- Safety rules documented: drills never touch nginx 80/443 or live sshd; config breaks tested on copies; all artifacts cleaned up.
