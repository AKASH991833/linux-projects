# LEARN.md: zero to production admin, in order

Work through the folders in number order. This file is the map plus the
"why" a beginner misses.

## 0. The vocabulary

- **distro**: a Linux flavor. Rocky Linux 9 is a free rebuild of RHEL, the
  paid distro most companies run. Learn on Rocky, work on RHEL: same commands.
- **root**: the admin account. `sudo` runs one command as root.
- **service/daemon**: a background program (nginx, sshd). systemd manages them.
- **package**: software installed by `dnf` (RHEL family) or `apt` (Ubuntu).

## 1. Install (folder 01)

Everything later assumes a clean, verified install. The habit that matters:
verify first (`cat /etc/os-release`, `df -hT`, `lsblk`), build second.

## 2. Network (folder 02)

Four questions answer most tickets: Do I have an IP? Do I have a route? Does
DNS resolve? Is the service listening and allowed? The six-step recipe in
folder 02 is these in order.

## 3. Storage (folder 03)

Partition = slice of a disk. Filesystem = how files live on a slice. LVM = a
layer between them so slices can grow live. fstab = the file that mounts
everything at boot; one typo and the mount silently vanishes (Ticket 11).

## 4. Services (folder 04)

A "web server" in a real company is two: Nginx faces the world (TLS, headers,
proxy), Apache/app does the work behind it. NFS shares directories to Linux
clients; Samba shares to Windows ones.

## 5. Security (folder 05)

Layers, not one wall: SELinux confines services even if they get hacked,
firewalld limits who can talk, key-only SSH kills password guessing, fail2ban
slows what is left, and the audit script tells you your score.

## 6. Backups (folder 06)

Full + incremental = one big Sunday copy, then only changes. The part most
beginners skip is the restore drill; it is the only step that proves anything.

## 7. Automation and monitoring (folder 07)

If you do it twice, script it. cron and systemd timers run scripts; Ansible
runs them on many servers at once; Prometheus/Grafana watch so you do not
have to.

## 8. Tickets (folder 08)

Real skill = calm diagnosis. Every ticket here follows the same rhythm:
reproduce, narrow (which layer?), find root cause, fix, prevent.

## 9-12. Logs, patches, runbooks, Docker

Logs are how servers talk to you (09). Patching is a process, not a command
(10). Runbooks turn 3 AM panic into a checklist (11). Docker moves the app
into containers; the admin work stays (12).
