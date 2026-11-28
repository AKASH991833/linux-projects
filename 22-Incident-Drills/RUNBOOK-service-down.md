# Runbook: service down

Symptom: HTTP 000 / connection refused, monitoring target down.
1. `systemctl status <svc>` — failed? why (last lines)?
2. `journalctl -u <svc> -n 50 --no-pager` — the real error.
3. `ss -ltnp | grep <port>` — is anything listening?
4. Fix: `systemctl restart <svc>`; if it fails, the journal says why.
5. Verify: real request (`curl`), not just "active".
Real drill capture: RHEL-Test/raw/47 (DRILL B)
