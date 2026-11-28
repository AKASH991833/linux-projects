# Safe Patching on RHEL (Real Security Updates, Zero Guesswork)

A live safe-patching run on the RHEL 9.8 practice VM (AWS EC2 i-0eb6a7967b6126df9),
captured end-to-end in [RHEL-Test/raw/54-safe-patching.txt](../RHEL-Test/raw/54-safe-patching.txt).

## How it works

Safe patching is a *procedure*, not a command. The point is: you know what will change
before it changes, you keep the blast radius small, and you can prove afterwards that
nothing broke.

### 1. Baseline before you touch anything
- `df -h /` first. dnf downloads RPMs into `/var/cache/dnf` and needs real room.
  On this VM the disk was at 94%; cleaning the dnf cache + old journals freed it to 86%
  *before* patching. Patching a nearly-full disk is how you get a half-written RPM db.
- `dnf check-update` lists every pending update **without installing**.
- `dnf updateinfo list security` narrows to RHSA security advisories only, with severity.

### 2. Security-only updates as the safe set
- `sudo dnf update --security -y` installs **only packages with a security advisory**.
  Feature/version churn stays out. This is the standard production pattern for
  "patch now without a change window".
- Live result on this VM: vim-minimal, xz/xz-libs, sudo, util-linux, xfsprogs,
  sssd-nfs-idmap and friends updated to the RHEL 9.8.z patch levels (see raw 54
  sections 4-6 for the before/after `rpm -q` versions).

### 3. Restart awareness
- `needs-restarting -r` (from yum-utils) tells you if the update requires a reboot
  (kernel, glibc, systemd). Exit code 1 = reboot needed, 0 = not.
  Our security set included a **new kernel** (5.14.0-687.10.1 -> 5.14.0-741.28.1 installed
  side-by-side) plus glibc, so the answer was **reboot required** (exit 1).

### 3b. Real bug this caught (raw 54, sections 9b-9c)
The first reboot came back on the **old** kernel. Cause: the root filesystem hit 95%
during the update, so initramfs generation for the new kernel silently failed -
vmlinuz was in /boot but its initramfs was missing, and grubby correctly refused to
default to an unbootable kernel. Fix: `dnf clean all` for space, rebuild with
`dracut -f /boot/initramfs-<ver>.img <ver>`, `grubby --set-default`, reboot again.
Second reboot came up on 5.14.0-741.28.1.el9_9 - proven in raw 55, section 10.
Lesson baked into the runbook: check disk space AND `grubby --default-kernel` after
any kernel update before you walk away.

### 4. Audit trail and rollback
- `dnf history` records every transaction with an ID, the command, and the packages.
- Rollback lever: `sudo dnf history undo <id>` reverts a transaction. Documented in the
  runbook; deliberately not executed here because undoing security updates would
  reopen the CVEs we just closed.

### 5. Post-patch health proof
- After patching, every service in the stack was re-checked
  (`systemctl is-active` across the 12 practice services, Prometheus targets,
  HAProxy stats, LDAP base search) - all healthy. Raw 55.

## Why no EBS snapshot?
EBS snapshots are billed storage - outside this project's hard ₹0 rule. The safety net
here is the procedure itself: security-only updates, `dnf history` rollback, and
health verification, and a controlled reboot when `needs-restarting -r` says so. On a paying account, a pre-patch snapshot would be step 0.

## Runbook (copy-paste)
```bash
df -h /                          # room for dnf cache?
dnf check-update                 # what's pending
dnf updateinfo list security     # what's security
sudo dnf update --security -y    # apply the safe set
needs-restarting -r              # reboot needed?
dnf history                      # audit trail
# health checks...
# rollback if ever needed: sudo dnf history undo <id>
```
