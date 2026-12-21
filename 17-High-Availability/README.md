# 17 — High Availability: HAProxy load balancing + keepalived VIP

The [two-node profile](../LAB.md) adds a floating LAN VIP with unicast VRRP. The original single-VIP exercise below is retained for comparison.

Roadmap item 5 of the advanced series. Built and proven for real across both
practice VMs on 2026-11-28.

## What is actually running

```
                 +----------------- RHEL 9.8 VM ------------------+
   client -->    | HAProxy 127.0.0.1:8080 (roundrobin, httpchk)   |
                 |   |- server rhel   127.0.0.1:8081 (local app)  |
                 |   '- server ubuntu 127.0.0.1:8082 --SSH -L-----> Ubuntu VM :8081
                 | keepalived: VIP 10.99.0.1/32 on lo,            |
                 |   vrrp_script pidof haproxy tracks the LB      |
                 +-------------------------------------------------+
```

## Proven live (2026-11-28)

1. **Load balancing:** 4 requests to :8080 answered RHEL, UBUNTU, RHEL,
   UBUNTU; stats show both servers UP (raw/37).
2. **Failover:** killed the Ubuntu backend — health checks (inter 2s, fall 2)
   marked it DOWN, and every request during the outage was still served 200
   by the RHEL backend. Restarted it — back UP, balancing resumed (raw/38).
3. **keepalived VIP lifecycle:** VIP 10.99.0.1/32 appears on lo in MASTER
   state; stopping haproxy makes the track script fail and keepalived
   removes the VIP; starting haproxy restores it with gratuitous ARPs
   (raw/39).

## Files

- `haproxy.cfg` — frontend :8080, backend webnodes (roundrobin, httpchk,
  inter 2s fall 2 rise 1), stats on 127.0.0.1:8404/stats
- `keepalived.conf` — lone-MASTER VRRP instance (eth0), VIP on loopback,
  vrrp_script tracking haproxy
- `ha-tunnel.service` — SSH -L 8082 tunnel to the Ubuntu backend (EC2 SG
  blocks direct high ports; same pattern as 16-Central-Logging)
- `backend.py` — the tiny named HTTP backend used on both VMs

## Honest EC2 notes (what differs on-prem)

- A *shared* VIP that floats between two EC2 instances is not possible with
  plain VRRP: AWS drops the adverts/IPs at the fabric. Real AWS HA uses an
  Elastic IP reassociated by a keepalived notify script + IAM role, or an
  ENI move, or (properly) an ALB/NLB. On-prem/bare-metal, the exact same
  keepalived.conf works with the VIP on eth0 and a second instance as BACKUP.
- SELinux adjustments needed on RHEL 9 for this stack (all documented,
  Enforcing kept): `http_port_t` on tcp/8404 for the stats listener,
  `setsebool -P haproxy_connect_any 1` for backends on non-standard ports,
  and the logtunnel module (v1.1) extended for the ssh known_hosts
  write/rename pattern.
- keepalived 2.2.8 refuses `interface lo`; VRRP runs on eth0 while the VIP
  is assigned `dev lo`.
