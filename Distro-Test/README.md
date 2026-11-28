# Distro Test: every runnable script, every real-world scenario, 8 distros

Date: 2026-11-28 (v2 — expanded from 5 RHEL-family distros x 7 scripts to
**8 distros x 11 test blocks**)

The repo's runnable scripts were executed inside **fresh containers** of eight
distros, one after another, on the AWS free-tier Ubuntu host
(`docker run --rm --privileged`, repo mounted read-only). Zero cost: no new
cloud resources, the host already runs 24x7.

Containers have no systemd, so this matrix proves script portability across
package managers, tools and distro defaults — full system behaviour (systemd
services, SELinux in Enforcing mode, firewalld serving) is proven on the real
RHEL 9.8 VM in [../RHEL-Test/](../RHEL-Test/).

Raw, unedited output per distro is in [raw/](raw/).

## The 11 test blocks (same commands, same order, every distro)

1. `sys-health.sh`
2. `disk-image-practice.sh` — real 512MB image, real GPT partition, real mkfs
3. `security-audit.sh`
4. `user-onboard.sh` + `user-offboard.sh` (create, sudo grant, archive, remove)
5. `backup.sh full` + `backup.sh inc` + `restore-drill.sh`
6. `log-watch.sh 60`
7. `rsync-backup.sh` over **real ssh** (localhost plays Server-02) — two runs,
   so the second exercises `--link-dest` hard-link snapshots + pruning
8. `lvm-setup.sh` — safe dry-run, then `--apply` on a real 35G loop disk
   (10G + 20G LVs, xfs, mounted)
9. `db-backup.sh` against a **live MariaDB** — real `shopdb` with rows, the
   dump, gzip integrity, then DROP the database and restore from the dump
10. distro-family facts (package manager, service names, firewall, SELinux,
    log paths — what a sysadmin must translate per distro)
11. `check-evidence-refs.sh` — repo evidence integrity

## Results

| Test | Ubuntu 24.04.5 LTS | Debian 12 | Amazon Linux 2023 | Rocky 9.9 | Alma 9.9 | CentOS Stream 9 | Fedora 45 | UBI 9.9 |
|---|---|---|---|---|---|---|---|---|
| 1 sys-health | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 2 disk-image | PASS | PASS | PASS | PASS | PASS | PASS | PASS | SKIP* |
| 3 security-audit | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 4 user on/offboard | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 5 backup + restore drill | DRILL PASSED | DRILL PASSED | DRILL PASSED | DRILL PASSED | DRILL PASSED | DRILL PASSED | DRILL PASSED | DRILL PASSED |
| 6 log-watch | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 7 rsync snapshots | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS |
| 8 LVM on loop disk | PASS** | PASS** | PASS** | PASS** | PASS** | PASS** | PASS** | PASS** |
| 9 MariaDB backup+restore | PASS | PASS | SKIP† | PASS | PASS | PASS | PASS | SKIP† |
| 10 family facts | recorded | recorded | recorded | recorded | recorded | recorded | recorded | recorded |
| 11 evidence integrity | PASS | PASS | PASS | PASS | PASS | PASS | PASS | PASS |

\* UBI 9 ships no `e2fsprogs`/`dosfstools` without a Red Hat subscription, so
the mkfs test cannot run there; everything else passed on UBI.
\** See "The one real container limit" below.
† `mariadb-server` is not in Amazon Linux 2023's default repos (it ships
`mariadb105-*` instead) and not in UBI without a subscription.

Audit scores differ per image (27/100 stock Debian-family and minimal images,
36–57/100 on RHEL-family) because the images ship different defaults — that is
the audit doing its job, and the raw files show the exact checks behind each
score.

## Real bugs this matrix found (all fixed in v1.24.0)

1. **`lvm-setup.sh`: the safe dry-run died after the first line — on every
   distro.** `run()` used `[[ $APPLY -eq 1 ]] && eval "$*"`, which returns 1
   when APPLY=0, and `set -e` then killed the script. The default mode (the
   one a careful admin runs first) had never actually worked. Fixed with an
   if/then; dry-run now prints the full plan everywhere.
2. **`db-backup.sh`: died on any fresh server** with
   `/srv/backups/db/...: No such file or directory` (the redirect target
   directory was never created), and a failed dump still left a broken gzip
   behind because the script had no error handling. Fixed with
   `set -euo pipefail` + `mkdir -p`; the dump is now verified by a real
   drop-and-restore drill on every distro that ships MariaDB.
3. **`check-evidence-refs.sh`: false "MISSING" alarms** for range references
   like `RHEL-Test/raw/46-47` (= captures 46 and 47, both on disk). The
   checker now expands numeric ranges.

(Found in the first 5-distro round, fixed in v1.4.0: `backup.sh` dying on
minimal images without the `hostname` binary, and `user-onboard.sh` crashing
where sudo is not installed.)

## Real distro differences this matrix surfaced (documented in the raws)

- **Debian/Ubuntu split `sfdisk`/`fdisk` into their own `fdisk` package**;
  RHEL ships them inside `util-linux`. Install `fdisk` before
  `disk-image-practice.sh` on the Debian family.
- **Debian and Ubuntu base images already have a `backup` user** — a locked
  system account (home `/var/backups`, shell `nologin`). `rsync-backup.sh`'s
  default `DEST_USER=backup` collides with it: an admin must give it a real
  home, a shell and unlock it for key login first (the raws show exactly
  this). RHEL-family images have no such account, so `useradd backup` just
  works there.
- **MariaDB 10.11 (Debian/Ubuntu) refuses `--user=mysql` bootstrap and
  setuid startups in a container** (EPERM); initialize without `--user` and
  start the daemon as the `mysql` user directly. MariaDB 10.5 (RHEL family)
  starts fine via `mysqld_safe --user=mysql`.
- **Amazon Linux 2023 has SELinux tooling** (`sestatus`) but names its
  MariaDB packages `mariadb105-*`.

## The one real container limit (every distro, verified)

Containers have no udev, so `lvcreate` cannot zero the first 4KiB of a new LV
(the zeroing needs the LV device node mid-command, and nothing creates it;
there is no config key to disable the zeroing). The script's `--apply` aborts
at that exact step in a container — captured verbatim in each raw file. The
identical layout is then completed with the two container accommodations
(`lvcreate -Zn` + `dmsetup mknodes`), proving the script's pv/vg/lv/xfs/mount
logic on every distro. On any real server or VM, udev exists and the script
runs as shipped.
