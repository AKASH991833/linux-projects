# Ticket 07: "Two machines have the same IP"

**Symptom:** Server-02 keeps dropping off the network; SSH sessions die.

**Diagnosis:**

```bash
ip -brief address                 # confirm our own address first
ip neigh show 192.168.10.12       # which MAC answers for the IP? changes = conflict
ping -c 3 192.168.10.12           # watch for replies with different MACs (arping is better)
sudo dnf install -y arping && sudo arping -D -I eth0 -c 3 192.168.10.12
journalctl | grep -i 'duplicate address'
```

**Root cause:** a new employee set Client-01 to the static IP 192.168.10.12
"because the internet was slow". Two hosts answered ARP for the server
address, so packets split between them.

**Fix:** set Client-01 back to DHCP, document that .11-.13 are reserved
server addresses, and reserve them on the DHCP server so they are never
handed out.

**Prevention:** DHCP range starts at .31 (see
[../02-Network-Configuration/](../02-Network-Configuration/)); static map
table pinned in the lab guide; `arpwatch` on Server-01 mails on MAC changes.
