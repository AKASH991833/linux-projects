# 21 — Architecture: the whole system on one page

Roadmap item 9 of the advanced series. Everything below is deployed and was
verified live on 2026-11-28 (evidence in RHEL-Test/raw/).

## The two boxes

```
                    AWS ap-south-1 (free tier, one shared SG, SSH only)
+----------------------------------+        +----------------------------------+
|  UBUNTU VM (24x7)                |        |  RHEL 9.8 VM (on-demand)         |
|  i-0c872bc8c57971e78             |        |  i-0eb6a7967b6126df9 (t2.micro)  |
|  13.200.47.239                   |        |  new IP each start (nip.io)      |
|                                  |        |                                  |
|  - rhel-launcher (127.0.0.1:8000)| start/ |  - nginx 80/443: ttyd terminal   |
|    starts/stops the RHEL VM -----| stop-->|    (the user's web console)      |
|  - HA backend :8081 "UBUNTU" <---|--------|-- HAProxy :8080 (roundrobin)     |
|  - restic OFFSITE repo <---------|-sftp---|-- restic local repo /srv         |
|  - SSSD client (NSS+PAM) --------|-389----|-- 389ds LDAP dc=abc,dc=local     |
|  - rsyslog fwd *.* to 127.0.0.1:5514 ----|-- rsyslog collector :514         |
|                                  |        |    -> /var/log/remote/<host>/    |
|                                  |        |  - Prometheus :9090 + node_exp   |
|                                  |        |  - Grafana :3000 (provisioned)   |
|                                  |        |  - keepalived VIP 10.99.0.1/32   |
|                                  |        |    (tracks HAProxy)              |
|                                  |        |  - AIDE (CIS) + cron 03:00       |
+----------------------------------+        +----------------------------------+
         All cross-VM traffic = SSH tunnels (SG is read-only):
         log-tunnel  : RHEL -R 5514:127.0.0.1:514  (Ubuntu -> RHEL syslog)
         ldap-tunnel : RHEL -R 3389:127.0.0.1:389  (Ubuntu -> RHEL LDAP)
         ha-tunnel   : RHEL -L 8082 -> Ubuntu:8081 (HAProxy -> backend)
         SELinux Enforcing on RHEL; custom module logtunnel v1.2
```

## Mermaid (renders on GitHub)

```mermaid
flowchart LR
    subgraph U["Ubuntu VM 24x7 (i-0c872bc8c57971e78)"]
        launcher["rhel-launcher :8000"]
        backend["HA backend :8081"]
        offsite["restic offsite repo"]
        sssd["SSSD client"]
        rsysfwd["rsyslog forwarder"]
    end
    subgraph R["RHEL 9.8 VM on-demand (i-0eb6a7967b6126df9)"]
        nginx["nginx+ttyd 80/443"]
        hap["HAProxy :8080 + keepalived VIP"]
        prom["Prometheus :9090 + node_exporter"]
        graf["Grafana :3000"]
        ldap["389ds :389 dc=abc,dc=local"]
        rsys["rsyslog collector :514"]
        restic["restic local repo"]
        aide["AIDE + CIS hardening"]
    end
    launcher -->|"start/stop (EC2 API)"| R
    hap -->|"ssh -L 8082 tunnel"| backend
    restic -->|"sftp copy"| offsite
    sssd -->|"ssh -R 3389 tunnel"| ldap
    rsysfwd -->|"ssh -R 5514 tunnel"| rsys
    graf --> prom
    hap --> nginx
```

## Data flows worth knowing

| flow | path | section |
|---|---|---|
| Web console | browser -> RHEL 443 (nip.io) -> ttyd | RHEL-Test |
| Metrics | node_exporter -> Prometheus -> Grafana (provisioned) | 15 |
| Logs | Ubuntu rsyslog -> tunnel 5514 -> RHEL :514 -> /var/log/remote/ | 16 |
| Web traffic | HAProxy :8080 -> RHEL backend + (tunnel 8082) Ubuntu backend | 17 |
| Backups | /srv/abc-data -> local repo -> sftp copy -> Ubuntu offsite | 18 |
| Identity | Ubuntu SSSD -> tunnel 3389 -> 389ds on RHEL | 19 |
| Code quality | push -> GitHub Actions (shellcheck, ansible, evidence) | 20 |

## Design decisions and their reasons (interview answers)

1. **Tunnels instead of opening ports** — the sandbox IAM role can't edit the
   shared security group (UnauthorizedOperation). Same payloads, zero new
   attack surface; documented where real networking would differ.
2. **389ds instead of FreeIPA** — FreeIPA wants 2GB+ RAM; t2.micro has 1GB.
   Same directory technology, honest constraint note.
3. **SELinux stays Enforcing** — every denial fixed with a minimal custom
   module (logtunnel v1.2) or a targeted port label, never permissive.
4. **Provisioned, not clicked** — Grafana datasource/dashboard, HAProxy,
   keepalived, rsyslog are all files in this repo; nothing lives only in a UI.
5. **RHEL VM stops when idle** — free tier is 750 shared hours/month; the
   launcher makes start/stop a one-click habit.
