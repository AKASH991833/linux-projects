<p align="center">
  <img src="Network-Diagrams/linux-server-lab.png" width="100%" alt="Linux Server Infrastructure — a two-server lab for a 50-user office">
</p>

<p align="center">
  <a href="#architecture"><strong>Architecture</strong></a> &nbsp; · &nbsp;
  <a href="#lab-results"><strong>Lab results</strong></a> &nbsp; · &nbsp;
  <a href="#modules"><strong>Modules</strong></a> &nbsp; · &nbsp;
  <a href="#quick-start"><strong>Quick start</strong></a> &nbsp; · &nbsp;
  <a href="#resources"><strong>Resources</strong></a>
</p>

# Linux system administration lab

I designed a network for **ABC Technologies**, a fictional company with 50 employees across five departments. The lab follows the work of a Linux administrator from provisioning the first server to recovering a failed service.

| [**28 modules**](#modules) | [**8 distributions**](Distro-Test/) | [**11 support tickets**](08-Real-Scenarios/) | [**4 recovery drills**](22-Incident-Drills/) |
|:---:|:---:|:---:|:---:|
| Configuration | Portability | Troubleshooting | Recovery |

**Start with a failure.** What happens when one web server goes offline? In the [HAProxy exercise](17-High-Availability/), the Ubuntu backend stopped responding. Health checks took it out of rotation, RHEL continued to return HTTP 200, and traffic split between both hosts again after recovery.

[![CI](https://github.com/AKASH991833/linux-projects/actions/workflows/ci.yml/badge.svg)](https://github.com/AKASH991833/linux-projects/actions/workflows/ci.yml) &nbsp; [Review the checks](20-CI/) · [Open the setup guide](Documentation/) · [Read the interview guide](INTERVIEW.md)

## Architecture

[![ABC Technologies office network with two Rocky Linux servers and two Ubuntu workstations](Network-Diagrams/abc-network.png)](Network-Diagrams/abc-network.png)

| Office network | Role |
|---|---|
| **Server 01** · Rocky Linux 9 | Web services, databases, shared files and monitoring |
| **Server 02** · Rocky Linux 9 | Backup storage and central log collection |
| **Admin 01** · Ubuntu | Ansible control node |
| **Client 01** · Ubuntu Desktop | Employee workstation for testing access |
| **LAN** · `192.168.10.0/24` | Gateway `192.168.10.1` · HR, Finance, Sales, IT and Operations |

[Network diagrams](Network-Diagrams/) · [System architecture](21-Architecture/) · [Back to top ↑](#linux-system-administration-lab)

## Lab results

The office diagram describes the target design. The exercises below use [RHEL 9.8](RHEL-Test/) and [Ubuntu on AWS](AWS-Test/). The separate [eight-distribution test matrix](Distro-Test/) covers script portability in containers. Service startup, SELinux enforcement and firewall behaviour require a full system.

### Monitoring

Prometheus reported both scrape targets up. The Grafana health endpoint responded and Node Exporter returned host metrics.

[![Prometheus targets, Grafana API and Node Exporter output](15-Monitoring/screenshots/prometheus-grafana-health.png)](15-Monitoring/screenshots/prometheus-grafana-health.png)

[Monitoring setup →](15-Monitoring/) · [Read the terminal output](Screenshots/raw/13-monitoring-health.txt)

<details>
<summary><strong>High availability</strong> · Inspect four requests and the virtual IP</summary>

Four requests alternated between the two backends. The capture also shows HAProxy health checks and the virtual IP managed by Keepalived.

![HAProxy round robin and virtual IP](17-High-Availability/screenshots/haproxy-roundrobin-vip.png)

[Failover walkthrough →](17-High-Availability/) · [Read the terminal output](Screenshots/raw/15-haproxy-roundrobin-vip.txt)

</details>

<details>
<summary><strong>Incident response</strong> · Walk through four break-and-fix drills</summary>

| Symptom | Diagnostic check | Recovery |
|---|---|---|
| Disk full | `df -h` and `du` | Identify the runaway log and reclaim space |
| HAProxy down | `systemctl status` and `journalctl` | Restart and verify HTTP 200 |
| Memory pressure | `free -m` and `ps` | Identify and stop the test process |
| Invalid configuration | `haproxy -c -f` | Correct the typo and validate before reload |

![Terminal records for four incident drills](22-Incident-Drills/screenshots/drills-evidence.png)

[Recovery runbooks →](22-Incident-Drills/) · [Read the terminal output](Screenshots/raw/19-drills-evidence.txt)

</details>

<details>
<summary><strong>Distribution coverage</strong> · Explore the 11 test blocks per container</summary>

The matrix covers Rocky Linux, AlmaLinux, CentOS Stream, RHEL UBI, Ubuntu, Debian, Fedora and Amazon Linux. Compare package managers, available tools and script output across environments.

[Test methodology](Distro-Test/) · [Raw results](Distro-Test/raw/)

</details>

[All screenshots](Screenshots/) · [Text captures](Screenshots/raw/) · [Back to top ↑](#linux-system-administration-lab)

## Modules

Choose a track to open its lab guides. Numbers match the folders in this repository.

<details open>
<summary><strong>Build the network</strong> · 6 modules</summary>

- `01` [Install Rocky Linux 9 and verify the host](01-Server-Installation/)
- `02` [Configure IP routes, DNS and firewall ports](02-Network-Configuration/)
- `03` [Expand LVM storage and troubleshoot full disks](03-Storage-Management/)
- `04` [Serve web traffic and share files over NFS and Samba](04-Services/)
- `24` [Test DNS records and DHCP leases](24-DNS-DHCP/)
- `21` [Read the architecture and master runbook](21-Architecture/)

</details>

<details>
<summary><strong>Protect access and data</strong> · 6 modules</summary>

- `05` [Set up SSH keys, SELinux, ACLs and fail2ban](05-Security/)
- `14` [Audit the baseline against CIS checks](14-CIS-Hardening/)
- `19` [Manage identities with LDAP and SSSD](19-Identity-FreeIPA/)
- `25` [Issue and renew a Let's Encrypt certificate](25-HTTPS-LetsEncrypt/)
- `06` [Schedule full and incremental backups](06-Backup-Recovery/)
- `18` [Restore an offsite restic backup](18-Backup-DR/)

</details>

<details>
<summary><strong>Operate and troubleshoot</strong> · 7 modules</summary>

- `07` [Schedule health checks with Bash and systemd](07-Automation-Monitoring/)
- `09` [Inspect journals and rotate logs](09-Log-Management/)
- `15` [Monitor hosts with Prometheus, Grafana and Alertmanager](15-Monitoring/)
- `16` [Collect logs through an SSH tunnel](16-Central-Logging/)
- `08` [Work through 11 support tickets](08-Real-Scenarios/)
- `11` [Follow the operations runbooks](11-Runbooks-SOP/)
- `22` [Reproduce and resolve four failures](22-Incident-Drills/)

</details>

<details>
<summary><strong>Keep services available</strong> · 4 modules</summary>

- `17` [Balance requests and test backend failure](17-High-Availability/)
- `23` [Replicate MariaDB from RHEL to Ubuntu](23-Database-Replication/)
- `10` [Plan package updates and reboots](10-Patch-Management/)
- `26` [Verify the kernel and services after patching](26-Safe-Patching/)

</details>

<details>
<summary><strong>Automate deployments</strong> · 5 modules</summary>

- `13` [Apply Ansible roles and check idempotence](13-Ansible-Automation/)
- `20` [Inspect ShellCheck and Ansible CI checks](20-CI/)
- `12` [Package the web stack with Docker Compose](12-Docker-Basics/)
- `27` [Validate AWS configuration and run Terraform locally](27-Terraform/)
- `28` [Run rootless Podman under SELinux](28-Containers/)

</details>

## Recovery checks

Use a dedicated, private destination on Linux with GNU tar, GNU coreutils and flock. Keep one configuration per destination and use absolute paths. The source list is whitespace separated. Start with a fresh full backup after upgrading or changing sources. Each incremental validates the previous archive chain, which adds disk reads. Concurrent writers exit 75. A failed tar leaves the previous snapshot in place.

```bash
export BACKUP_SOURCES=/srv/abc-data BACKUP_DIR=/srv/abc-backups
bash 06-Backup-Recovery/scripts/backup.sh full
# After changing the source data
bash 06-Backup-Recovery/scripts/backup.sh inc
RESTORE_ROOT=/srv/abc-drill bash 06-Backup-Recovery/scripts/restore-drill.sh
```

Restore only trusted archives. A restore point consists of the selected archive, its .chain checksum list and all earlier archives in that list. Copy them together. The drill verifies SHA-256 and replays additions and deletions in a fresh directory. Inspect application data before using it. Checksums detect corruption and cannot authenticate an untrusted source. Keep a separate protected offsite copy. Preserve backup.snar, backup.snar.chain and backup.snar.sha256 for continued backups. If state verification fails, preserve the old files and start a new full backup. Retention protects dependencies, so actual disk use can exceed the retention window. Legacy files without manifests require manual review.

The CI summary displays check names, exit codes, health categories and audit counts. A successful audit command can report failed policy checks. The service job uses an isolated MariaDB database and tests Fail2ban ban and unban with a documentation IP in a separate network namespace. Its polling backend substitutes for journald in the container.

## Running the nine lab checks

Use `bash run-all-tests.sh` only on a disposable VM with noninteractive sudo, fdisk, dosfstools and e2fsprogs. It creates a temporary user without sudo, may create the it group, and runs backup and restore against temporary fixtures. Review test-output/*.txt privately, including the exit code of each check. An overall nonzero exit indicates a failure. Inspect any partially created lab account after interruption. The historical AWS results cover individual commands. For unprivileged regression checks run `bash 20-CI/regression.sh`.

## Quick start

Run the health report and partition a practice disk image without root access. The storage exercise uses a file, so you can try it without a spare disk.

```bash
git clone https://github.com/AKASH991833/linux-projects.git
cd linux-projects
bash 07-Automation-Monitoring/scripts/sys-health.sh
bash 03-Storage-Management/scripts/disk-image-practice.sh
```

<details>
<summary><strong>Backup and restore lab</strong> · Requires administrator privileges</summary>

Review the [backup configuration](06-Backup-Recovery/) and destination on your lab server before running the scripts.

```bash
sudo bash 06-Backup-Recovery/scripts/backup.sh full
sudo bash 06-Backup-Recovery/scripts/restore-drill.sh
```

</details>

## Resources

| Goal | Open |
|---|---|
| Build the lab on an 8 GB laptop | [Two-VM setup](Documentation/) |
| Learn one topic at a time | [Linux study guide](LEARN.md) |
| Practise troubleshooting | [Support tickets](08-Real-Scenarios/) · [Runbooks](11-Runbooks-SOP/) |
| Prepare for interviews | [Questions and answers](INTERVIEW.md) · [Résumé examples with evidence](RESUME.md) |

---

**MIT license** · The company and office network are fictional lab examples. &nbsp; [Back to top ↑](#linux-system-administration-lab)
