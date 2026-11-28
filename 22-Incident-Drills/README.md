# 22 — Incident Drills: break it for real, then fix it

List-2 item 1. Four production-style failures, each caused on purpose on the
RHEL 9.8 VM and fixed live, with the exact commands. Raw captures:
RHEL-Test/raw/46 (disk) and 47 (service/memory/config).

The habit this builds: **every incident is BREAK -> SYMPTOM -> DIAGNOSE ->
FIX -> VERIFY.** Never fix blind; never skip verify.

| drill | failure | key diagnosis command | fix |
|---|---|---|---|
| A | disk full (tmpfs 50M) | `df -h` then `du -ah \| sort -rh` | remove runaway log |
| B | service down (haproxy killed) | `systemctl status`, `journalctl -u` | `systemctl start` + verify HTTP 200 |
| C | memory pressure (400MB eater) | `free -m`, `ps aux --sort=-%mem` | end runaway / rightsize |
| D | broken config (haproxy.cfg typo) | `haproxy -c -f` (BEFORE reload) | fix keyword, re-check |

## Per-drill runbooks

- `RUNBOOK-disk-full.md`
- `RUNBOOK-service-down.md`
- `RUNBOOK-memory-pressure.md`
- `RUNBOOK-config-break.md`

## Safety rules used (copy these)

- Drills never touch nginx on 80/443 (the web terminal) or live sshd.
- Config breaks are tested on COPIES of configs, validated with the tool's
  own checker (`haproxy -c`, `nginx -t`, `sshd -t`) before any reload.
- All drill artifacts are cleaned up afterwards.
