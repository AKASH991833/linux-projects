# Alerting: Prometheus rules + Alertmanager + a real receiver (all free, all local)

Monitoring that nobody hears is a dashboard, not monitoring. This folder adds
the alerting half of the stack: Prometheus evaluates rules, Alertmanager
dedupes/groups/routes them, and a receiver actually records each alert.
Proven live on the AWS RHEL 9.8 VM - see
[../../RHEL-Test/raw/48-alerts-proof.txt](../../RHEL-Test/raw/48-alerts-proof.txt).

## How it works

```
node_exporter (metrics) -> Prometheus (evaluates rules.yml every interval)
      |  rule true for its "for:" duration -> alert goes pending -> firing
      v
Alertmanager (localhost:9093) groups by alertname, waits group_wait 10s,
      sends the notification to the receiver
      v
alert-sink.py (tiny webhook on 127.0.0.1:9101) appends one line per alert
      to /var/log/alerts/alerts.log, including the RESOLVED line when it clears
```

- `rules.yml` - three real rules: **InstanceDown** (`up == 0` for 30s,
  critical), **DiskSpaceLow** (root filesystem under 20% free for 1m,
  warning), **HighMemoryPressure** (over 90% memory used for 1m, warning).
- `alertmanager.yml` - one route to the `filelog` receiver,
  `send_resolved: true` so recoveries are recorded too.
- `alert-sink.py` - 20-line webhook receiver; writes
  `status severity alertname instance summary` per alert. No paid service, no
  card: the "pager" is a log file. Swap the webhook URL for email/Slack later
  by editing only `alertmanager.yml`.
- `alertmanager.service`, `alert-sink.service` - systemd units, both enabled.

## Proof (raw capture 48)

1. `systemctl stop node_exporter` on the live VM.
2. Prometheus state walked `inactive -> pending -> firing` in ~60s.
3. Alertmanager showed the alert active; the sink logged
   `firing critical InstanceDown`.
4. `systemctl start node_exporter`; the sink logged `resolved` and the rule
   went back to inactive.

Bonus truth: the VM's root disk really was at 92% during the capture, so
**DiskSpaceLow fired for real** in the same run - the alert found an actual
problem, not a staged one. (It briefly resolved mid-capture because stopping
node_exporter removes the metric itself; that nuance is visible in the log
and is a good interview talking point: alerts depend on the exporter being
alive - which is exactly what InstanceDown covers.)

## Try it

```bash
sudo install -m 0755 alertmanager amtool /usr/local/bin/   # from the release tarball
sudo cp alertmanager.yml /etc/alertmanager/
sudo cp rules.yml /etc/prometheus/          # + rule_files/alerting keys in prometheus.yml
sudo cp alert-sink.py /usr/local/bin/
sudo cp alertmanager.service alert-sink.service /etc/systemd/system/
sudo systemctl enable --now alertmanager alert-sink && sudo systemctl restart prometheus
sudo systemctl stop node_exporter           # watch /var/log/alerts/alerts.log
```
