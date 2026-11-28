# 15 — Monitoring Stack: Prometheus + node_exporter + Grafana

Roadmap item 3 of the advanced series. Installed and verified for real on the
AWS RHEL 9.8 practice VM (t2.micro, i-0eb6a7967b6126df9) on 2026-11-28.
All open-source, zero cost.

## What runs

| piece | version | port | service |
|---|---|---|---|
| Prometheus | 2.55.1 (LTS) | 9090 | prometheus.service |
| node_exporter | 1.8.2 | 9100 | node_exporter.service |
| Grafana OSS | 13.3.2 | 3000 | grafana-server.service |

## Layout

- `prometheus.yml` — scrape config: Prometheus itself + node job (localhost:9100), 15s interval
- `systemd/` — unit files for prometheus and node_exporter (dedicated system users, Restart=on-failure)
- `grafana/grafana.repo` — official Grafana RPM repo for RHEL-family
- `grafana/provisioning/datasource-prometheus.yml` — Prometheus datasource, pinned `uid: prometheus`
- `grafana/provisioning/dashboard-provider.yml` — file-based dashboard provider
- `node-overview.json` — provisioned dashboard: CPU busy %, memory used %, load1, root FS used %

## Install (RHEL 9)

```bash
# prometheus + node_exporter from upstream tarballs
sudo dnf install -y wget tar
wget https://github.com/prometheus/prometheus/releases/download/v2.55.1/prometheus-2.55.1.linux-amd64.tar.gz
wget https://github.com/prometheus/node_exporter/releases/download/v1.8.2/node_exporter-1.8.2.linux-amd64.tar.gz
# extract, copy binaries to /usr/local/bin, create prometheus/node_exporter
# system users, install the two unit files, daemon-reload, enable --now

# grafana from the official repo
sudo cp grafana/grafana.repo /etc/yum.repos.d/
sudo dnf install -y grafana
sudo cp grafana/provisioning/* /etc/grafana/provisioning/<datasources|dashboards>/
sudo cp node-overview.json /var/lib/grafana/dashboards/
sudo systemctl enable --now grafana-server
```

## Verified real output (2026-11-28)

- Both Prometheus targets `health: up` (prometheus + node jobs)
- `curl localhost:9090/-/healthy` → "Prometheus Server is Healthy."
- Query via Grafana's datasource proxy returned live data:
  `node_load1{job="node"} = 3.51` on the t2.micro
- Grafana 13.3.2 `/api/health` → `{"database": "ok", ...}`
- Provisioned dashboard found via API: "RHEL 9 Node Overview" (uid rhel9node)

Raw captures: `RHEL-Test/raw/31-monitoring-install.txt`,
`32-prometheus-queries.txt`, `33-grafana-stack.txt`.

## Gotcha found by testing (#7)

Changing the `uid` of an already-provisioned Grafana datasource makes
provisioning fail on restart ("Datasource provisioning error: data source not
found") and Grafana 13 then stops serving. Pin the uid from day one. Recovery
on a fresh box: `systemctl stop grafana-server`, remove
`/var/lib/grafana/grafana.db`, start again — file-provisioned datasources and
dashboards come back automatically.
