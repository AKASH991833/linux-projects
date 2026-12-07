# Operator runbook: recover the service, not just the files

This is a **disposable, local Linux lab**. Use sample orders only. Do not
run the outage or reconciliation steps against production or a shared
machine. The demo writes through a controlled CLI or runner, not an HTTP
write endpoint.

## 1. Prepare and record the baseline

- **VM mode:** use two clean Linux VMs (for example Rocky Linux and
  Ubuntu) on an isolated lab network. Provision with the Ansible setup
  documented in the module README. Confirm that both inventory entries
  point at throwaway guests, not your laptop or production.
- **Process mode:** use the local runner to start independent processes,
  ports and database paths on one host. Label the result “process-level
  test.” This does not exercise a VM boot, guest networking, SELinux or
  systemd.
- Check that client traffic reaches the **primary**. Record the node name,
  HTTP status, and ordered IDs from `GET /health` and `GET /orders`.
  A 200 response without the expected data is **not** an accepted recovery.
- Take a consistent SQLite online backup. Keep it independent of the
  primary’s runtime database path; in a two-guest exercise retain a copy
  outside the primary guest. Record the backup timestamp, the newest
  backed-up order ID/timestamp, and the expected recoverable ID set.
  Include a planned post-backup order if the exercise measures data loss.

## 2. Declare the outage and recover

1. Record outage start (`t0`) immediately before stopping the primary VM
   or process. Stop or fence the lab writer so only one node can accept
   writes. Record the first failed client probe and detection time
   separately from the outage time.
2. Restore the verified backup to a **fresh** standby database path while
   its demo service is stopped or before starting it. Do not overwrite a
   working service database. If a leftover `-wal`, `-shm`, or `-journal`
   file is present, stop and use a clean path; do not delete those files
   from a live database. Never copy an open SQLite database file as
   a substitute for a SQLite online backup.
3. Start the standby. Probe it directly first. Check `/health`, confirm
   the standby node identity, and verify `/orders` contains the exact
   expected recoverable IDs, with expected values where the runner
   checks them. If the backup is corrupt, a service probe fails, or the
   data is wrong, **stop here**. Keep the route from selecting it and
   retain the evidence for diagnosis.
4. Switch the client route to the standby. Probe again **through the
   client endpoint**, verifying both HTTP and the expected authoritative
   data. This is the recovery acceptance time (`t1`).
5. Once accepted, make the standby the only authoritative writer. If
   demonstrating failback, create a new sample order on the standby and
   record it so that a stale failback cannot appear to pass.

## 3. Fail back without losing post-failover writes

Keep traffic on the standby while bringing the original primary back
**isolated from writes and out of client routing**. Quiesce any scripted
writes before taking a consistent backup from the active standby, then
reconcile the original primary from that copy. Compare the full expected
ID set, including the order written after failover, and check its health
before routing traffic to it again. After the switch, run the client
checks once more and re-enable a single writer only on the accepted node.

If reconciliation or either check fails, keep the client route on the
last known-good standby and keep the stale primary out of service. Do
not redirect traffic just because the original primary responds to
health checks. If neither copy is trustworthy, stop the drill and retain
both databases and logs; do not attempt to merge lab copies in place.

## 4. Measure and retain the evidence

| Measure | Calculation | Evidence |
| --- | --- | --- |
| Detection latency | First failed/alerting probe time minus `t0` | Timestamped probe log; say “probe detected” rather than claiming an alert if none was sent |
| RTO (observed recovery time) | `t1 − t0`, after successful routed HTTP **and** data checks | Monotonic duration plus UTC timestamps in the runner output |
| RPO (observed backup exposure) | `t0 − controller-observed commit of newest backed-up order`, in seconds | Backed-up order timestamp and outage start on a comparable clock |
| Order loss in the drill | Pre-outage committed order IDs minus recovered IDs | Report exact simulated IDs and count, not just a duration |
| Safe failback | Post-failover order still visible through the client endpoint after switchback | Node identity, data and HTTP checks on both sides of cutover |

RTO/RPO here are observations of the fixture, not uptime or recovery
promises. If the backup has no orders or clocks are not comparable,
report the RPO measurement as unavailable rather than using zero.
Record native core latency only if that is what the evidence actually
measured, and include the complete runner transcript beside any
screenshot. Use [the incident template](incident-template.md) to
summarize an actual run. At the end, stop the lab services and remove
only disposable data after retaining the evidence you need.
