# Screenshots

Every screenshot in this repo comes from a real command run on a live Linux
system. The [raw/](raw/) folder holds the plain-text capture behind each PNG:
same commands, same output, verbatim. If a PNG ever looks too small to read,
its raw file says the same thing.

| Screenshot | What it shows | Raw capture |
|---|---|---|
| [01 post-install verify](../01-Server-Installation/screenshots/post-install-verify.png) | fresh-server health checks | [txt](raw/01-post-install-verify.txt) |
| [02 network checks](../02-Network-Configuration/screenshots/network-checks.png) | IPs, route, DNS, listeners | [txt](raw/02-network-checks.txt) |
| [03 disk image partitioning](../03-Storage-Management/screenshots/disk-image-partition.png) | sfdisk + mkfs on a practice disk | [txt](raw/03-disk-image-partition.txt) |
| [05 permissions and ACLs](../05-Security/screenshots/permissions-acl.png) | setgid 2770, ACLs, SUID find | [txt](raw/05-permissions-acl.txt) |
| [06 backup run](../06-Backup-Recovery/screenshots/backup-run.png) | full then incremental tar backup | [txt](raw/06-backup-run.txt) |
| [06 restore drill](../06-Backup-Recovery/screenshots/restore-drill.png) | DR restore test, passed | [txt](raw/06-restore-drill.txt) |
| [07 health report](../07-Automation-Monitoring/screenshots/sys-health.png) | sys-health.sh thresholds | [txt](raw/07-sys-health.txt) |
| [08 disk-full triage](../08-Real-Scenarios/screenshots/disk-full-triage.png) | finding 300 MB of junk, safely | [txt](raw/08-disk-full-triage.txt) |
| [09 log analysis](../09-Log-Management/screenshots/log-analysis.png) | awk over a web access log | [txt](raw/09-log-analysis.txt) |
| [05 SELinux + firewalld on RHEL 9 family](../05-Security/screenshots/rhel-selinux-firewalld.png) | real firewalld change + SELinux Enforcing on AlmaLinux 9.3 | [txt](raw/10-rhel-selinux-firewalld.txt) |
| [07 user management on RHEL 9 family](../07-Automation-Monitoring/screenshots/rhel-user-management.png) | useradd/chage/userdel on AlmaLinux 9.3 | [txt](raw/11-rhel-user-management.txt) |

| [21 stack services overview](../21-Architecture/screenshots/services-overview.png) | every component live at once on the RHEL VM: 389ds, HAProxy, keepalived, Prometheus, node_exporter, Grafana, rsyslog collector, tunnels (how: one systemctl listing, filters the stack services) | [txt](raw/12-services-overview.txt) |
| [15 Prometheus + Grafana health](../15-Monitoring/screenshots/prometheus-grafana-health.png) | both scrape targets UP, Grafana API ok, node_exporter serving real metrics (how: Prometheus /api/v1/targets + Grafana /api/health + /metrics) | [txt](raw/13-monitoring-health.txt) |
| [16 central logging](../16-Central-Logging/screenshots/central-logging.png) | the Ubuntu VM's own log files (sshd, sssd, kernel, sudo...) sitting in /var/log/remote on the RHEL collector (how: rsyslog over the SSH tunnel, split per host + per program) | [txt](raw/14-central-logging.txt) |
| [17 HAProxy round-robin + VIP](../17-High-Availability/screenshots/haproxy-roundrobin-vip.png) | 4 requests alternate UBUNTU/rhel, both backends UP with L7 health checks, keepalived VIP 10.99.0.1 on lo (how: curl x4 + stats CSV + ip addr) | [txt](raw/15-haproxy-roundrobin-vip.txt) |
| [18 restic snapshots](../18-Backup-DR/screenshots/restic-snapshots.png) | real snapshots in /srv/restic-repo + the DR restore area used in the restore drill (how: restic snapshots with the password file, ls of /srv) | [txt](raw/16-restic-snapshots.txt) |
| [19 389ds live](../19-Identity-FreeIPA/screenshots/389ds-live.png) | directory instance "abc" running, listening on 389/636, suffix dc=abc,dc=local served (user/group data import + SSSD login proof: RHEL-Test/raw 40-45) | [txt](raw/17-389ds-live.txt) |
| [14 hardening evidence](../14-CIS-Hardening/screenshots/hardening-evidence.png) | authselect sssd profile, 13 audit rules loaded, AIDE database + daily cron in place (how: authselect/audit rules/cron files checked on the live box) | [txt](raw/18-hardening-evidence.txt) |
| [22 incident drills](../22-Incident-Drills/screenshots/drills-evidence.png) | all 4 drill captures present with exit code 0, rsyslog healthy after the drills (how: capture headers + service status right after the drill run) | [txt](raw/19-drills-evidence.txt) |
| [14 SELinux enforcing](../14-CIS-Hardening/screenshots/selinux-enforcing.png) | Enforcing in config AND runtime, custom logtunnel module installed, zero AVC denials (how: getenforce + semodule + ausearch) | [txt](raw/20-selinux-enforcing.txt) |

How these PNGs are made: each one is rendered 1:1 from its raw terminal
capture (same text, monospace, dark terminal style) so it stays readable at
any size. The nine 2026-11-28 captures above come from the live AWS RHEL 9.8
VM; the plain-text originals sit in raw/ next to them, unchanged.

Honesty note: the first nine were captured on an Ubuntu 22.04 cloud VM (the
prompt labels show which lab role each command belongs to); the last two come
from a real AlmaLinux 9.3 live session (the free RHEL-9 twin used because
paid RHEL is not available free). Anything that still needs dedicated
hardware steps (installing the OS, attaching a physical disk) is documented
as exact lab commands in each folder instead of being faked.
