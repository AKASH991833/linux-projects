#!/bin/bash
# (re)create the lab client namespace + veth pair, then restart dhcpd on veth0
ip netns del dhcpc 2>/dev/null || true
ip link del veth0 2>/dev/null || true
ip netns add dhcpc
ip link add veth0 type veth peer name veth1
ip link set veth1 netns dhcpc
ip addr add 192.168.66.1/24 dev veth0
ip link set veth0 up
ip netns exec dhcpc ip link set lo up
ip netns exec dhcpc ip link set veth1 up
sysctl -w net.ipv4.conf.veth0.rp_filter=2 >/dev/null
firewall-cmd --zone=trusted --add-interface=veth0 >/dev/null 2>&1 || true
systemctl restart dnsmasq
