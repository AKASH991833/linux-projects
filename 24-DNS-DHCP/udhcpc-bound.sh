#!/bin/sh
# shellcheck disable=SC2154  # ip, mask, interface, router are set by udhcpc
# udhcpc hook: apply the lease (busybox on RHEL ships no default script)
[ "$1" = "bound" ] || [ "$1" = "renew" ] || exit 0
ip addr add "$ip/$mask" dev "$interface"
ip route add default via "$router" 2>/dev/null
