# Resume Writeup - How To Present This Project

Every bullet below is backed by a section of this repo and live terminal
captures in `RHEL-Test/raw/` (57 numbered captures, 01-57). If you say it in
an interview, you can show it here.

## Ready-to-use resume bullets

**Linux System Administration Project - RHEL 9 on AWS EC2 (self-driven)**

- Built and operate a 28-section hands-on Linux lab on a RHEL 9.8 EC2 instance,
  with every claim backed by 57 timestamped live terminal captures, not
  tutorials. ([RHEL-Test/](RHEL-Test/))
- Administered a 12-service production-style stack (HAProxy, Keepalived,
  Prometheus, Grafana, MariaDB, dnsmasq, ISC dhcpd, 389ds LDAP, rsyslog,
  Alertmanager, node_exporter) with post-change health verification as standard
  practice. ([26-Safe-Patching/](26-Safe-Patching/))
- Implemented central logging: rsyslog forwarding from a second (Ubuntu) VM over
  a reverse SSH tunnel, with a custom SELinux policy module (logtunnel, 3
  iterations) to keep the whole path under Enforcing mode - never permissive.
  ([16-Central-Logging/](16-Central-Logging/), [14-CIS-Hardening/](14-CIS-Hardening/))
- Built high availability: HAProxy load balancing with health checks and live
  backend failover, plus a Keepalived VRRP virtual IP, failover proven on
  capture. ([17-High-Availability/](17-High-Availability/))
- Set up MariaDB master-to-replica replication across two VMs over an SSH
  tunnel with GTID positioning, plus nightly backup and a tested restore.
  ([23-Database-Replication/](23-Database-Replication/))
- Ran a full monitoring + alerting stack: Prometheus, Grafana, node_exporter
  and Alertmanager with real alert rules; the DiskSpaceLow alert caught the
  server's actual 92%-full disk during testing. ([15-Monitoring/](15-Monitoring/))
- Applied CIS hardening (authselect, auditd, AIDE, sshd hardening, firewall)
  with before/after OpenSCAP scans to prove the score improvement.
  ([14-CIS-Hardening/](14-CIS-Hardening/))
- Performed safe patching: security-only updates (`dnf update --security`,
  157 packages), needs-restarting analysis, dnf history audit trail and
  rollback path; caught and fixed a real kernel initramfs failure caused by a
  full filesystem, then verified the new kernel with a full service health
  pass. ([26-Safe-Patching/](26-Safe-Patching/))
- Ran four live incident drills (disk full, service down, memory pressure,
  broken config) end-to-end: break on purpose, diagnose, fix, verify, document
  the runbook. ([22-Incident-Drills/](22-Incident-Drills/))
- Configured core network services: dnsmasq authoritative DNS zone (abc.local)
  served to both VMs and ISC dhcpd issuing a real lease to a network-namespace
  client. ([24-DNS-DHCP/](24-DNS-DHCP/))
- Verified and documented a real Let's Encrypt HTTPS deployment (ECDSA cert,
  nginx TLS termination, webroot auto-renewal) with an external chain
  verification. ([25-HTTPS-LetsEncrypt/](25-HTTPS-LetsEncrypt/))
- Worked infrastructure-as-code: Terraform validated against a free-tier AWS
  config and the full init/plan/apply/destroy workflow executed on the local
  provider. ([27-Terraform/](27-Terraform/))
- Ran containers with rootless podman: built an image from a Containerfile,
  published ports, exec'd inside, proved PID-namespace isolation and SELinux
  confinement (container_t under Enforcing). ([28-Containers/](28-Containers/))
- Practiced backup and DR: restic encrypted snapshots, a timed restore drill
  and an offsite copy to a second VM. ([18-Backup-DR/](18-Backup-DR/))
- Debugged and fixed 10+ real environment bugs along the way (SELinux denials,
  a deaf dnsmasq DHCP on the AWS kernel, a kernel initramfs failure, container
  port and naming conflicts) - each root-caused, fixed and documented in the
  changelog. ([CHANGELOG.md](CHANGELOG.md))

## How to talk about it in an interview

**"Tell me about this project."** - It's a self-built RHEL 9 administration
lab on AWS free tier. The rule was: everything runs for real and every claim
has a capture. 57 raw terminal captures sit next to the writeups, so the repo
is proof, not notes.

**"Why should I believe you actually did this?"** - Every section links its
raw evidence with timestamps, instance IDs and real error output - including
the failures. The changelog lists the bugs found *by* testing and how they
were fixed.

**"Describe a hard problem you debugged."** - Good options: the SELinux
dontaudit denial that silently killed cross-VM database replication (fixed by
extending a custom policy module, still Enforcing), or the security update
that installed a new kernel whose initramfs never got built because the disk
was full - the server rebooted onto the old kernel and grubby had correctly
refused the broken one. Both are in the repo with the full trail.

**"How do you keep cost under control?"** - The whole lab is free-tier: one
RHEL VM started only while working, one small Ubuntu jump host, no paid
services, and even Terraform apply against AWS deliberately skipped with the
reasoning written down.

## Interview themes and where to point

| Theme | Point at |
|---|---|
| Services & troubleshooting | 04-Services, 08-Real-Scenarios, 22-Incident-Drills |
| Security mindset | 05-Security, 14-CIS-Hardening, 25-HTTPS-LetsEncrypt |
| Monitoring & alerting | 15-Monitoring, 07-Automation-Monitoring |
| HA & reliability | 17-High-Availability, 18-Backup-DR, 23-Database-Replication |
| Automation & IaC | 13-Ansible-Automation, 27-Terraform, 20-CI |
| Modern tooling | 28-Containers, 12-Docker-Basics |
| Operational maturity | 11-Runbooks-SOP, 26-Safe-Patching, CHANGELOG |
