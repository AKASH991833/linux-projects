# Runbook: broken config

Symptom: service fails to reload/start after an edit.
1. Validate BEFORE reload, always: `haproxy -c -f`, `nginx -t`, `sshd -t`,
   `named-checkconf`, `rsyslogd -N1`, `visudo -c`.
2. The checker names file + line — read the first error, not the last.
3. Fix the syntax; re-run the checker.
4. Only then `systemctl reload`.
5. Verify the service actually came up (status + a real request).
Real drill capture: RHEL-Test/raw/47 (DRILL D)
