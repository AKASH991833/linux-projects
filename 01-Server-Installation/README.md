# 01 - Server Installation

## Goal

Install Rocky Linux 9 on Server-01 and Server-02 and verify both are healthy
before anything else is built on them.

## Lab note

This is the one phase that needs real VMs. On an 8 GB laptop run only
Server-01 and Server-02 (2 GB RAM each) to start, as the
[lab setup guide](../Documentation/lab-setup.md) explains. Rocky Linux 9 is a
free, community rebuild of RHEL, so what you practice here matches the paid
Red Hat systems used in most companies.

## Partitioning scheme (Server-01, 60 GB disk)

| Mount | Size | Type | Why |
|---|---|---|---|
| /boot | 1 GB | xfs | kernels and boot files |
| / | 25 GB | xfs | OS and packages |
| /srv | 10 GB | xfs (LVM later) | company data, grown in 03 |
| /backup | 20 GB | xfs (LVM later) | local backup landing zone |
| swap | 2 GB | swap | matches 2 GB RAM |

/srv and /backup start as plain partitions during install and move to LVM in
[03-Storage-Management](../03-Storage-Management/), so the disk can grow later
without downtime.

## After the install: verify

Run these on the fresh server. This screenshot is a real run on a live Linux
box:

![post-install checks](screenshots/post-install-verify.png)

Raw capture: [../Screenshots/raw/01-post-install-verify.txt](../Screenshots/raw/01-post-install-verify.txt)

Checklist:

```bash
cat /etc/os-release        # right OS and version?
uname -sr                  # kernel version
nproc && free -h           # CPU and RAM as planned?
df -hT                     # all mounts present, right filesystems?
lsblk                      # disks and partitions match the plan?
uptime                     # box is up
```

## First boot tasks

```bash
sudo dnf update -y                    # see 10-Patch-Management
sudo dnf install -y vim net-tools bind-utils rsync tar firewalld chrony
sudo systemctl enable --now firewalld chronyd
sudo hostnamectl set-hostname server-01.abc.local
```

Next: [02-Network-Configuration](../02-Network-Configuration/)
