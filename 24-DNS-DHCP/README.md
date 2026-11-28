# DNS + DHCP: a real zone and real leases on the lab network

Every network service starts with these two. DNS: dnsmasq serves the
`abc.local` zone (forward + reverse) for both lab VMs and keeps forwarding to
the internet. DHCP: ISC dhcpd hands real leases to a client - proven with the
full DISCOVER/OFFER/REQUEST/ACK handshake.

Proof captures: [../RHEL-Test/raw/51-dns-proof.txt](../RHEL-Test/raw/51-dns-proof.txt)
and [../RHEL-Test/raw/52-dhcp-proof.txt](../RHEL-Test/raw/52-dhcp-proof.txt).

## How it works

```
DNS (dnsmasq on RHEL, 127.0.0.1:53 + 192.168.66.1:53)
  abc.local zone: rhel/db/grafana/prometheus.abc.local -> 127.0.0.1
                  ubuntu.abc.local -> 13.200.47.239
  reverse: 1.0.0.127.in-addr.arpa -> rhel.abc.local
  everything else -> forwarded to the VPC resolver (169.254.169.253)
  Ubuntu queries it over ssh -R 5353:127.0.0.1:53 (SG blocks port 53)

DHCP (ISC dhcpd on RHEL, veth0 = 192.168.66.1)
  EC2 has no real L2 clients, so the lab builds one:
  veth pair -> veth1 lives in namespace "dhcpc" (a real separate net stack)
  busybox udhcpc in the namespace does a real 4-way handshake;
  dhcp-lab.service recreates the pair at boot before dhcpd starts
```

## The proof (capture 52)

- Full handshake both sides logged: client `broadcasting discover`, server
  `DHCPDISCOVER/DHCPOFFER/DHCPREQUEST/DHCPACK`, lease 192.168.66.102/24.
- Client got the address AND the default route; server's
  `/var/lib/dhcpd/dhcpd.leases` records the lease.
- Client then resolves `db.abc.local` through the DNS server option it got by
  DHCP. The two halves of this section meet.

## Three bugs found by testing (the good part)

1. **dnsmasq DHCP silently never answered** on RHEL 9.8's kernel: tcpdump
   showed the DISCOVER arriving on veth0, dnsmasq logged nothing, foreground
   unconfined mode behaved the same, zero AVCs (dontaudit disabled to check).
   Swapped the DHCP role to ISC dhcpd - same client, same link, handshake
   completed immediately. dnsmasq keeps the DNS role.
2. **Recreating the veth pair under a running dhcpd kills it quietly**
   (`receive_packet failed on veth0: Network is down`): a plain
   `systemctl start dhcpd` on the stale service is a no-op. dhcp-lab.service
   recreates the interfaces BEFORE dhcpd starts, and a restart (not start) is
   required after any recreate.
3. **A leftover firewalld ruleset silently REJECTED UDP to veth0** while ICMP
   and raw DHCP worked (PF_PACKET bypasses netfilter INPUT). The AMI ships a
   firewalld nftables table even though the service looks absent - veth0 is
   now added to the trusted zone inside `dhcp-lab-setup.sh`.

## Files

- `dnsmasq-abc-local.conf` - the abc.local zone + forwarding
- `dhcpd.conf`, `sysconfig-dhcpd` - the DHCP scope
- `dhcp-lab-setup.sh` + `dhcp-lab.service` - build the client namespace/veth at boot
- `udhcpc-bound.sh` - client hook applying the lease (busybox ships none on RHEL)
