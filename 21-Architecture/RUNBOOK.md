# Master Runbook — operating the two-VM practice stack

Verified commands, in the order you need them. Everything here was run for
real on 2026-11-28.

## 1. Start the RHEL VM (it is kept stopped to save free-tier hours)

From the Ubuntu VM (13.200.47.239):

```bash
curl -s -X POST http://127.0.0.1:8000/api/start
curl -s http://127.0.0.1:8000/api/status   # wait for "running"; terminal_url has the new IP
```

Or from a browser: open the launcher page and press "RHEL chalu karo".
The web terminal is the terminal_url (nginx + ttyd on 443).

## 2. After boot: what comes up automatically

All of these are `systemctl enable`d, so nothing manual is needed:

- log-tunnel (Ubuntu :5514 -> rsyslog :514), ldap-tunnel (Ubuntu :3389 ->
  389ds :389), ha-tunnel (local :8082 -> Ubuntu :8081)
- rsyslog collector, dirsrv@abc, haproxy, keepalived, prometheus,
  node_exporter, grafana-server
- AIDE daily check (cron 03:00), restic backup (abc-backup.sh)

Give the tunnels ~30s to establish, then verify:

```bash
systemctl is-active log-tunnel ldap-tunnel ha-tunnel rsyslog dirsrv@abc \
  haproxy keepalived prometheus node_exporter grafana-server
```

## 3. Verify each section (30 seconds each)

```bash
curl -s localhost:9090/-/healthy                                   # 15 monitoring
sudo ls /var/log/remote/                                           # 16 logging
for i in 1 2; do curl -s 127.0.0.1:8080; done                      # 17 HA (RHEL/UBUNTU)
ip -4 addr show lo | grep 10.99                                    # 17 VIP
sudo RESTIC_PASSWORD_FILE=/root/.restic-pass restic -r /srv/restic-repo snapshots  # 18
ldapsearch -x -D "cn=Directory Manager" -w <pass> -b dc=abc,dc=local "(uid=akash.dev)" dn  # 19
```

On the Ubuntu VM:

```bash
id akash.dev        # 19: resolves from the RHEL LDAP
```

## 4. Stop the RHEL VM when done

```bash
curl -s -X POST http://127.0.0.1:8000/api/stop
curl -s http://127.0.0.1:8000/api/status   # "stopped"
```

## 5. Disaster paths

- **RHEL VM lost entirely:** rebuild a fresh RHEL 9.8, then follow
  18-Backup-DR/RUNBOOK.md to restore data from the offsite restic repo on
  the Ubuntu VM, and re-apply configuration with the Ansible roles in
  13-Ansible-Automation/ (site.yml).
- **One web backend down:** nothing to do — HAProxy health checks route
  around it (proved in 17). Restart the backend; it rejoins automatically.
- **Tunnel down:** `systemctl restart log-tunnel` (or ldap-/ha-tunnel);
  they are Restart=always, so this is only needed after long outages.
- **Grafana not serving after a config change:** check provisioning errors
  first (`journalctl -u grafana-server | grep -i provision`); the known
  uid-change gotcha and recovery are in 15-Monitoring/README.md (finding #7).

## 6. Security posture to remember

- SELinux is Enforcing on the RHEL VM. If a new service fails with
  "Permission denied" and no obvious cause: `sudo grep denied
  /var/log/audit/audit.log | tail`, then extend logtunnel.te or add a port
  label. Never setenforce 0 as a fix.
- nginx on 80/443 serves the web terminal — do not repurpose those ports.
- Lab passwords live only on the VMs (/root/...), never in this repo.
