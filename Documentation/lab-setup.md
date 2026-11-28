# Lab Setup Guide (works on an 8 GB laptop)

## Machines

Start with 2 VMs, add the rest when RAM allows:

| VM | RAM | Disk | OS | Role |
|---|---|---|---|---|
| Server-01 | 2 GB | 60 GB | Rocky Linux 9 | main server |
| Server-02 | 1.5 GB | 40 GB | Rocky Linux 9 | backup + logs |
| Admin-01 | 1 GB | 20 GB | Ubuntu 22.04 | Ansible (add later) |
| Client-01 | 2 GB | 25 GB | Ubuntu Desktop | employee PC (add later) |

VirtualBox or VMware Workstation Player both work and are free. Download the
Rocky 9 DVD ISO from rockylinux.org.

## Virtual network

1. Create a Host-Only or Internal network: 192.168.10.0/24, DHCP on for the
   .31-.60 range only.
2. Give Server-01 a second NIC on NAT for internet during install and
   patching; the internal NIC carries the static .11 address.
3. Snapshot each VM right after install ("clean base") so every phase can be
   retried from scratch.

## Order to build

Follow the numbered folders in order: 01 install -> 02 network -> 03 storage
-> 04 services -> 05 security -> 06 backups -> 07 automation -> then break
things on purpose with the tickets in 08.

## No VM at all?

A large part still runs anywhere Linux runs, with zero root and zero risk:

```bash
bash 03-Storage-Management/scripts/disk-image-practice.sh
bash 07-Automation-Monitoring/scripts/sys-health.sh
BACKUP_SOURCES=$HOME/demo BACKUP_DIR=/tmp/demo-backup bash 06-Backup-Recovery/scripts/backup.sh full
BACKUP_DIR=/tmp/demo-backup bash 06-Backup-Recovery/scripts/restore-drill.sh
```

That is exactly how the screenshots in this repo were produced: real runs,
captured verbatim, with the raw text next to each image in
[../Screenshots/raw/](../Screenshots/raw/).
