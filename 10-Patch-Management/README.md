# 10 - Patch Management

## Goal

Servers stay patched without surprise reboots or broken mornings.

## The ABC policy

| When | What |
|---|---|
| Daily | dnf-automatic downloads updates (does NOT install) |
| Sunday 03:00 | install security updates on Server-02 first (backup server = canary) |
| Sunday 04:00 | Server-01 security updates, reboot if the kernel changed |
| Monthly | full update including non-security, same window |

## Commands

```bash
sudo dnf check-update --security          # what security updates wait?
sudo dnf updateinfo list security         # same, with CVE IDs
sudo dnf update -y --security             # apply security only
sudo dnf history                          # what changed and when
sudo dnf history undo 12                  # roll back transaction 12
needs-restarting -r                       # does this update need a reboot? (dnf-utils)
```

## dnf-automatic (download only)

```bash
sudo dnf install -y dnf-automatic
# /etc/dnf/automatic.conf:  upgrade_type = security, apply_updates = no
sudo systemctl enable --now dnf-automatic.timer
```

## Kernel updates without fear

```bash
sudo dnf update -y kernel                 # installs ALONGSIDE the old kernel
# Rocky keeps 3 kernels; if the new one misbehaves, pick the old one in GRUB.
uname -r                                  # running kernel
sudo grubby --default-kernel              # what boots next
```

Ticket [04-unexpected-restart](../08-Real-Scenarios/04-unexpected-restart.md)
shows why apply_updates = no matters: patching chose its own 3 AM reboot
before this policy existed.
