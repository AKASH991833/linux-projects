# 18 — Backup & Disaster Recovery with restic

Roadmap item 6 of the advanced series. Run for real on the RHEL 9.8 VM with a
full disaster drill on 2026-11-28. Free/open-source only.

## Design (3-2-1 on a budget)

- **Local repo:** /srv/restic-repo on the RHEL VM — fast restores.
- **Offsite copy:** a second restic repo on the Ubuntu VM, synced with
  `restic copy` over sftp (uses the log-tunnel keypair from
  16-Central-Logging). Two machines, two copies, one offsite.
- **What is backed up:** /srv/abc-data — real configs from this repo's
  sections (rsyslog collector, haproxy, keepalived, prometheus, grafana
  datasource) plus an app dir with "customer data".
- **Retention:** keep 7 daily + 4 weekly, prune + `restic check` after every
  run (see abc-backup.sh).

## The disaster drill (the part that matters)

Done live, captured in raw/41:

1. Deleted /srv/abc-data/app/customers.txt and overwrote app.conf with
   garbage — production data gone/corrupted.
2. `restic restore fa103016 --target /srv/dr-restore` — 10 files/dirs back.
3. Verified restored content matches the pre-disaster state exactly
   (customers.txt and the clean app.conf).
4. Copied back over production. `restic check`: no errors.

Dedup proof: the second backup of the damaged tree only stored 1.6 KiB new
data (raw/40 shows "0 new, 1 changed, 4 unmodified").

## RUNBOOK: full restore to a fresh machine

See RUNBOOK.md — the exact steps, including rebuilding from only the offsite
copy on the Ubuntu VM.

## Files

- `abc-backup.sh` — install to /usr/local/sbin/; daily backup + offsite copy
  + retention + integrity check. Password read from /root/.restic-pass
  (chmod 600, never in the repo).

Raw evidence: RHEL-Test/raw/40..42.
