# Distro Test: the portable scripts, run across the RHEL family

Date: 2026-11-28

The repo's runnable scripts were executed inside **fresh containers** of five
RHEL-family distros, one after another, on the AWS free-tier Ubuntu host
(docker `--privileged`, repo mounted read-only). Containers have no systemd, so
this matrix proves script portability across package managers, tools and
defaults — full system behaviour (systemd, SELinux, firewalld, httpd/nginx
serving) is proven on the real RHEL 9.8 VM in [../RHEL-Test/](../RHEL-Test/).

Raw, unedited output per distro is in [raw/](raw/).

## What ran in each container

`sys-health.sh`, `disk-image-practice.sh` (real mkfs), `security-audit.sh`,
`user-onboard.sh` + `user-offboard.sh`, `backup.sh full` + `inc`, and
`restore-drill.sh` — same commands, same order, on every distro.

| Distro image | Result |
|---|---|
| `rockylinux:9` (Rocky Linux 9.9) | All tests pass; health OK, audit 37/100 (stock container), backup + restore DRILL PASSED |
| `almalinux:9` (AlmaLinux 9.9) | All tests pass; health OK, audit 37/100, DRILL PASSED |
| `quay.io/centos/centos:stream9` | All tests pass; health OK, audit 50/100, DRILL PASSED |
| `fedora:latest` (Fedora Linux 45) | All tests pass; health OK, audit 37/100, DRILL PASSED |
| `registry.access.redhat.com/ubi9/ubi` (Red Hat UBI 9.9) | All tests pass; health OK, audit 50/100, DRILL PASSED |

Raw: [rocky](raw/rockylinux-9.txt) · [alma](raw/almalinux-9.txt) ·
[centos-stream9](raw/centos-stream9.txt) · [fedora](raw/fedora-latest.txt) ·
[ubi9](raw/ubi-latest.txt)

## Real fixes this matrix produced

1. **`backup.sh` died on minimal images** (`hostname: command not found` —
   CentOS Stream 9, Fedora and UBI containers do not ship the `hostname`
   binary, and `set -e` killed the script). Now falls back to `uname -n`.
   Found by the matrix, fixed, and the whole matrix re-run green.
2. **`user-onboard.sh`** wrote to `/etc/sudoers.d/` unconditionally and crashed
   where sudo is not installed; it now skips the grant with a clear message.

## Honest notes

- Audit scores differ per image (37 vs 50) because the images ship different
  defaults — that is the audit doing its job, and the raw files show why.
- Red Hat UBI 9 has no `e2fsprogs`/`dosfstools` packages without a Red Hat
  subscription, so the disk-image mkfs test cannot run there; everything else
  passed on UBI. Noted in its raw file.
- The incremental restore drill tests the newest archive; the matrix writes a
  real changed file between full and incremental so the incremental is
  non-empty (an empty incremental is a valid but pointless drill).
