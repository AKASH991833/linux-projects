# Ticket 04: "Server-02 restarted in the middle of the night"

**Symptom:** morning check shows uptime of 7 hours, not 40 days.

**Diagnosis:**

```bash
uptime
last -x | head -20            # shutdown/reboot entries, who and when
journalctl --list-boots       # one line per boot
journalctl -b -1 -e           # END of the previous boot: the last messages
sudo ausearch -m avc -ts boot # any SELinux panic trail?
```

**Root cause found:** `journalctl -b -1 -e` ended with "kvm: guest shutdown"
and `last -x` showed a clean `reboot` at 03:12, right after
`dnf-automatic` installed a new kernel. It was an automatic patch reboot,
not a crash.

**Fix:** nothing to repair, but the reboot window was wrong: production
should reboot in the Sunday 04:00 maintenance window, not whenever patches
land.

**Prevention:** configured dnf-automatic to download-only and scheduled
reboots into the maintenance window. See
[../10-Patch-Management/](../10-Patch-Management/).
