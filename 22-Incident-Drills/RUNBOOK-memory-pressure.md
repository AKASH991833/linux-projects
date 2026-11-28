# Runbook: memory pressure / OOM

Symptom: slow box, swap climbing, OOM-killer in logs.
1. `free -m` — available vs used vs swap.
2. `ps aux --sort=-%mem | head` — the eater.
3. `sudo grep -i "oom\|killed process" /var/log/messages` — did OOM strike?
4. Fix: kill/restart the runaway; rightsize; add swap only as a bandage.
5. Verify: `free -m` back to normal; service healthy.
Real drill capture: RHEL-Test/raw/47 (DRILL C)
