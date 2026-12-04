# Incident report template: primary web/database outage

> **Template, not test evidence.** Replace each placeholder with a fact from
> your actual run. Mark any unexecuted check **Not tested** with a reason.

## Incident summary

| Field | Value |
| --- | --- |
| Run UTC date / incident ID | [value] |
| Code revision / runner command | [commit or patch ID; command] |
| Environment | [two VMs and guest releases **or** two processes on one host] |
| Affected service / endpoint | [value] |
| Simulated trigger | [what actually stopped; whether it was a VM, service, or process] |
| User-visible impact | [client observations, status/error and duration] |
| Root cause and contributing factors | [facts from this run; do not present the injected failure as a real production incident] |
| Final status | [recovered / safely aborted / not tested] |

## Timeline (UTC)

| Timestamp | Observation or action | Evidence |
| --- | --- | --- |
| [time] | Primary healthy; record baseline order IDs | [raw log / screenshot] |
| [time] | Consistent backup completed; record newest backed-up order and its timestamp | [path and log reference] |
| [time] | Primary stopped; clock for recovery starts | [runner / VM console] |
| [time] | First failing probe or real alert | [probe / alert evidence] |
| [time] | Standby restored and direct health/data checks accepted | [log] |
| [time] | Client accepted standby health and authoritative order data; recovery clock stops | [log] |
| [time] | Sample order added to authoritative standby, if run | [log] |
| [time] | Original primary reconciled; safe failback accepted, or why it was blocked | [log] |

## Acceptance report

| Check | Expected | Result / evidence |
| --- | --- | --- |
| Infrastructure provisioned twice | Second play reports no unintended changes | [PASS / FAIL / NOT TESTED] |
| Primary outage visible to client | Failure before a verified replacement is routed | [status or error] |
| Standby direct probe | Healthy, correct node, exact recoverable records | [IDs and route] |
| Client after failover | Healthy response and expected authoritative IDs | [status, node, IDs] |
| Failback preserves new standby order | Verified original primary serves it after switchback | [status, node, same ID] |
| Abort readiness | A failed check does not send traffic to an unverified node | [how tested or not tested] |

- **Observed RTO:** [elapsed seconds] from outage injection to successful
  client HTTP and data checks.
- **Observed RPO:** [elapsed seconds] from newest backed-up order to outage
  injection, or N/A if the clock/data cannot support the measurement.
- **Orders not recovered:** [count and sample IDs]. If none, cite the compared
  ID sets. These are exercise measurements, not production promises.

## Evidence and prevention

- **Raw transcript:** [relative file path, exact environment and command].
- **Screenshot:** [relative file path]. Say whether this is a captured
  console or a rendered transcript. Include the corresponding raw log.
- **Prevention:** [one concrete change, owner and acceptance test].
- **Known limits:** [unverified namespaces/OSs/host networking, monitoring
  mode, storage failover, and anything not observed in this run].
