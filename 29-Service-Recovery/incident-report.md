# Incident report: lab primary lost during service operation

**Type:** planned disaster-recovery rehearsal, generated demo data only.
**Date:** 4 December 2026 (UTC).

## Impact and cause

The drill deliberately took the primary offline after a successful backup
and one extra acknowledged write. A client probe detected HTTP 503. The
last acknowledged order, `order-003`, was outside the backup and did not
appear on the recovered standby. No actual customer records were involved.

## What the responder did

1. Validated the pre-fault route against the primary and confirmed test data.
2. Restored the saved database to the standby. The gateway refused an
   intentionally wrong expected dataset even though the candidate was healthy.
3. Switched to the standby only after verifying readiness and exact
   database records through the client route.
4. Wrote `order-004` on the recovered standby. Reconciled the original
   primary from that authoritative copy, then moved client traffic back.
   Verified that `order-004` remained visible afterwards.

| Test mode | Environment | RTO observed | RPO exposure | Result |
| --- | --- | ---: | ---: | --- |
| Process-level | Two processes on one Debian 13 host | 0.267 s | 1.344 s | [PASS](evidence/process-drill.txt) |
| VM power cut | Two booted Debian 13 QEMU guests (software emulation) | 5.893 s | 7.193 s | [PASS](evidence/qemu-drill.txt) |


The recovery point exposure is measured on the controller from the newest
surviving order's acknowledged commit; it is not a promised recovery
objective. The simulated loss was 1 order; failback preserved the order
written after recovery. Exact events are available in the linked raw logs.

## Improvements before any production rollout

- Shorten the data-loss window with periodic consistent snapshots or a
  replicated data store designed for the needed recovery point.
- Add a real monitoring receiver, independent client probes, and documented
  ownership for the promotion decision.
- Define explicit write fencing and one authoritative writer for all
  clients. The lab deliberately has only a controlled CLI writer.
- Rehearse encrypted off-host retention and corruption handling on a
  separate storage host. A temporary controller copy is not an off-site
  retention strategy.
