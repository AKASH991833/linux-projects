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

Honesty note: the first nine were captured on an Ubuntu 22.04 cloud VM (the
prompt labels show which lab role each command belongs to); the last two come
from a real AlmaLinux 9.3 live session (the free RHEL-9 twin used because
paid RHEL is not available free). Anything that still needs dedicated
hardware steps (installing the OS, attaching a physical disk) is documented
as exact lab commands in each folder instead of being faked.
