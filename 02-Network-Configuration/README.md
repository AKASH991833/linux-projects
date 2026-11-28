# 02 - Network Configuration

## Goal

Give every machine its address, name resolution and gateway, then lock down
which ports answer. Nothing in the later phases works until this is right.

## IP plan

| Host | IP | How |
|---|---|---|
| Gateway (router) | 192.168.10.1 | existing |
| Server-01 | 192.168.10.11/24 | static |
| Server-02 | 192.168.10.12/24 | static |
| Admin-01 | 192.168.10.13/24 | static |
| Clients | 192.168.10.31-60 | DHCP |

## Static IP with NetworkManager (Rocky 9)

```bash
sudo nmcli con mod "System eth0" \
  ipv4.addresses 192.168.10.11/24 \
  ipv4.gateway 192.168.10.1 \
  ipv4.dns "192.168.10.12 8.8.8.8" \
  ipv4.method manual
sudo nmcli con up "System eth0"
```

## Name resolution

Server-02 runs dnsmasq for the lab (or use /etc/hosts for 4 machines):

```bash
# /etc/hosts on every machine
192.168.10.11  server-01.abc.local server-01
192.168.10.12  server-02.abc.local server-02
192.168.10.13  admin-01.abc.local  admin-01
```

## Firewall: only what the phase needs

```bash
sudo firewall-cmd --permanent --add-service=ssh
sudo firewall-cmd --permanent --add-service=http --add-service=https
sudo firewall-cmd --permanent --add-service=nfs        # only on Server-01
sudo firewall-cmd --reload
sudo firewall-cmd --list-all
```

## Verify it works

Real run: addresses, default route, DNS answers and open ports.

![network checks](screenshots/network-checks.png)

Raw capture: [../Screenshots/raw/02-network-checks.txt](../Screenshots/raw/02-network-checks.txt)

## Troubleshooting recipe (in this order)

1. `ip -brief address` : does the interface have the right IP?
2. `ip route` : is there a default route via 192.168.10.1?
3. `ping 192.168.10.1` : can we reach the gateway? (Layer 3)
4. `dig server-01.abc.local` : does DNS resolve?
5. `ss -tuln | grep :80` : is the service even listening?
6. `sudo firewall-cmd --list-all` : is the firewall allowing it?

Most "network is down" tickets are one of these six. The full IP-conflict and
gateway tickets are in [08-Real-Scenarios](../08-Real-Scenarios/).
