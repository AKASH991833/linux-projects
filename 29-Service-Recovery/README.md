# Service recovery, failover and failback

**Client impact:** A primary node goes offline. Clients see HTTP 503 until a
fresh standby restores a database backup and returns the expected records
through the actual client route. After new data is written on the standby,
the original primary is brought back, reconciled from the standby, and only
then selected again.

![Two-node service recovery and failback architecture](architecture.svg)

The demo service is an HTTP orders API with SQLite, not a production website
or high-availability product. It deliberately has one controlled CLI writer
and a read-only HTTP interface. The gateway is loopback-only and only switches
after both readiness **and** data verification. Failover is a gated operator
action automated by the drill; there is no consensus, automatic promotion,
distributed lock or guarantee of zero downtime.

## Run the fast path (no VM, no root)

From this directory, on a Linux machine with Python 3:

```bash
python3 test_service.py
python3 drill.py --evidence /tmp/abc-process-evidence
```

A [CI workflow](../.github/workflows/service-recovery.yml) runs these two fast checks once installed on GitHub. The YAML parses locally; a hosted run is not claimed.

It creates two independent processes and database paths, records a planned
post-backup order that should be missing, and checks that a recovery candidate
with wrong data is rejected. It then preserves a new standby order through
failback. Use a new evidence directory or omit that option. This mode does
not test genuine VM shutdown, boot networking, or systemd.

## Run the two-VM path (no paid cloud)

Use a Linux x86-64 host with Python 3, QEMU (`qemu-system-x86_64` and
`qemu-img`), OpenSSH tools, `genisoimage`, and recent Ansible Core. Obtain the
[Debian 13 genericcloud image and SHA512SUMS](https://cloud.debian.org/images/cloud/trixie/latest/)
from Debian and verify the published checksum before using it. Use a fresh
working directory on a local disk with space for two copy-on-write guests.
The script uses software emulation, not KVM, and boots two guests with
private overlay disks. SSH and the demo API are forwarded only to loopback.
The API has no authentication: do not expose these guests on a public network.

```bash
set -o pipefail
python3 qemu_lab.py --image "$HOME/Downloads/debian-13-genericcloud-amd64.qcow2" \
  --work /tmp/abc-vm-drill | tee abc-vm-drill.txt
```

If the image stalls in GRUB under software emulation, extract its own
matching kernel and initramfs (requires `debugfs` from e2fsprogs and temporary
disk space) and use direct boot:

```bash
image="$HOME/Downloads/debian-13-genericcloud-amd64.qcow2"
python3 extract_cloud_boot.py "$image" /tmp/abc-vm-boot
python3 qemu_lab.py --image "$image" --work /tmp/abc-vm-direct \
  --kernel /tmp/abc-vm-boot/vmlinuz --initrd /tmp/abc-vm-boot/initrd.img
```

The runner uses disposable instance keys, applies Ansible twice, and fails
if the second run makes any changes. It injects the fault by killing **only
the QEMU process it started for the primary**; there is no command that
powers off the host or a manually configured remote server. The primary
reboots isolated and disabled at the service level until recovery. A failed
run leaves its local working directory for inspection; the QEMU processes
created by the runner are stopped during cleanup. Keep only relevant logs,
not disks, seed images or keys. Use a fresh work path for each rehearsal.

For an existing pair of disposable VMs, use [the Ansible baseline](ansible/)
and [the operator runbook](operations.md); don't direct the QEMU runner or
this lab inventory at a machine you use for real work.

## How to read and present the results

- **RTO:** monotonic time from fault injection to accepted HTTP 200 with the
  expected data through the gateway. It does not include provisioning or the
  later failback.
- **RPO (observed exposure):** elapsed time between the controller observing
  the newest recoverable order commit and the fault; also report exactly
  which acknowledged orders were not recoverable. This uses a single
  controller clock to avoid VM clock skew.
- **Root cause:** deliberately injected primary failure, discovered by a
  failed gateway probe. The lab logs the alert event; it does not forward it
  to an external monitoring service.
- **Safe failback:** primary is stopped, its old WAL is checkpointed, and
  the latest standby copy is restored to it before selecting the route.
  No automatic data merge or manual override is attempted.

Use [the incident report template](incident-template.md) to add your own
rehearsal results. Lab measurements are not a service-level guarantee.

## Evidence from completed runs

[Incident report](incident-report.md) · [raw logs and images](evidence/)

- **Process-level:** **PASS**, RTO 0.267 s, observed RPO exposure 1.344 s. Two processes on one Debian 13 host.
- **VM power cut:** **PASS**, RTO 5.893 s, observed RPO exposure 7.193 s. Two booted Debian 13 QEMU guests (software emulation).

[![Terminal transcript from the service recovery drill](evidence/qemu-drill.png)](evidence/qemu-drill.txt)

The PNG renders the actual terminal output. Click it for the underlying raw transcript.

[![SQLite restore safety regression](evidence/sqlite-restore-guard.png)](evidence/sqlite-restore-guard.txt)

The regression verifies that a fresh restore refuses leftover SQLite journal
files without publishing a database or changing those files. The five unit
tests passed on the updated code; the VM results above are historical.

Ansible transcripts omit incidental dependency warnings and shorten local checkout paths. Task and recap results are unchanged.
