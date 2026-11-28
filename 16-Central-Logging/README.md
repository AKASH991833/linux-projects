# 16 — Central Logging: rsyslog collector + SSH tunnel + SELinux

Roadmap item 4 of the advanced series. Built and verified for real across the
two practice VMs on 2026-11-28: the **Ubuntu VM ships its logs to the RHEL 9.8
VM**, which stores them per-host and per-program.

## Architecture (what is actually running)

```
Ubuntu VM (i-0c872bc8c57971e78)                RHEL 9.8 VM (i-0eb6a7967b6126df9)
rsyslog omfwd -> 127.0.0.1:5514 --SSH -R--> rsyslog imtcp :514 (ruleset "remote")
                                              -> /var/log/remote/<hostname>/<program>.log
                                              + persistent journald + logrotate (14 days)
```

Why the tunnel: both VMs share one AWS security group and the sandbox role may
not edit it (UnauthorizedOperation), so TCP 514 between them is closed. The
reverse SSH tunnel carries the same syslog-over-TCP payload through port 22,
which is already open. In a real network you would open 514 (or 6514 TLS)
between subnets instead — the rsyslog configs are identical either way.

## Files

- `10-remote-server.conf` — collector side: imtcp input on 514 bound to a
  `remote` ruleset writing to /var/log/remote/%HOSTNAME%/%PROGRAMNAME%.log
- `client-forward.conf` — sender side: `*.*` over TCP with a disk-assisted
  queue and retries (goes on the Ubuntu VM as 99-forward-to-rhel.conf)
- `log-tunnel.service` — systemd unit for `ssh -N -R 5514:127.0.0.1:514`
  with a dedicated ed25519 keypair (on the RHEL VM)
- `logrotate-remote-logs` — daily, 14 rotations, compress, reload rsyslog
- `logtunnel.te` — the custom SELinux module (finding #8, below)

Plus: journald set to `Storage=persistent` with /var/log/journal on the collector.

## Verified real output (2026-11-28)

- Collector listening on 0.0.0.0:514, config passes `rsyslogd -N1`
- Live Ubuntu logs landing on the RHEL box:
  /var/log/remote/ip-172-31-10-168/{kernel,systemd,sshd,sudo,central-test,...}.log
- Marker test lines verified inside those files (raw/36)
- logrotate dry-run accepts the remote-logs policy

Raw captures: `RHEL-Test/raw/34-logging-server.txt`,
`35-selinux-tunnel.txt`, `36-central-logging-e2e.txt`.

## Finding #8: SELinux vs the tunnel (the interesting part)

The tunnel service failed with a bare `Permission denied` (exit 203/EXEC) and
**no AVCs** in ausearch. Confirmed SELinux by starting it under
`setenforce 0` (worked), then found the dontaudit-hidden denials directly in
/var/log/audit/audit.log:

1. `init_t -> ssh_exec_t { execute }` — systemd may not exec the ssh client
2. `init_t -> ssh_home_t { write }` — ssh cannot write known_hosts
3. `init_t -> rsh_port_t { name_connect }` — the -R channel into port 514
   (514 is typed rsh_port_t, not just syslogd_port_t)

Fix: a small custom module (`logtunnel.te`, source in this dir), built with
checkmodule + semodule_package and installed with semodule. SELinux stays
**Enforcing**; only the tunnel's exact needs are allowed. Audit2allow's
broader suggestions (nis_enabled boolean, passwd_t write) were rejected.

Lesson recorded: `ausearch -m avc -ts recent` can miss denials; grep
/var/log/audit/audit.log, and remember dontaudit hides them until
`semodule -DB`.
