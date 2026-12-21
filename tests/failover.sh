#!/usr/bin/env bash
# Disposable CI runner only. All service listeners live in private namespaces.
set -euo pipefail
cd "$(dirname "$0")"
dir=$(mktemp -d)
bridge="labbr$$"
ns=("lab$$-client" "lab$$-a" "lab$$-b")
cleanup() {
  set +e
  for n in "${ns[@]}"; do
    ip netns pids "$n" | xargs -r kill
    ip netns del "$n"
  done
  ip link del "$bridge"
  rm -rf "$dir"
}
trap cleanup EXIT
python3 render_pair.py "$dir"
ip link add "$bridge" type bridge
ip link set "$bridge" up
for i in 0 1 2; do
  n=${ns[i]}
  v="v$i-$$"
  ip netns add "$n"
  ip link add "$v" type veth peer name eth0 netns "$n"
  ip link set "$v" master "$bridge"
  ip link set "$v" up
  ip -n "$n" link set lo up
  ip -n "$n" addr add "10.77.0.$((i==0?3:i))/24" dev eth0
  ip -n "$n" link set eth0 up
done
start_proxy() {
  ip netns exec "${ns[$1]}" haproxy -db -f "$dir/$1-haproxy.cfg" &
  proxy=$!
}
for i in 1 2; do
  n=${ns[i]}
  mkdir "$dir/$i"
  echo "node$i" > "$dir/$i/index.html"
  ip netns exec "$n" python3 -m http.server 80 --directory "$dir/$i" >/dev/null 2>&1 &
  start_proxy "$i"
  if [[ $i == 1 ]]; then primary=$proxy; fi
  ip netns exec "$n" keepalived -n -l -P -f "$dir/$i-keepalived.conf" \
    -p "$dir/$i-main.pid" -r "$dir/$i-vrrp.pid" &
done
assert_owner() {
  local owner=$1 other=$((3-$1)) body
  for _ in {1..30}; do
    if ip -n "${ns[owner]}" -4 addr show | grep -F '10.77.0.20/' >/dev/null &&
       ! ip -n "${ns[other]}" -4 addr show | grep -F '10.77.0.20/' >/dev/null &&
       body=$(ip netns exec "${ns[0]}" curl --noproxy '*' -fsS -m 2 http://10.77.0.20:8080/) &&
       [[ $body =~ ^node[12]$ ]]; then
      echo "VIP exclusively on node $owner, HTTP OK ($body)"
      return
    fi
    sleep 1
  done
  echo "VIP ownership or HTTP check failed for node $owner" >&2
  exit 1
}
assert_owner 1
kill "$primary"
wait "$primary" || true
assert_owner 2
start_proxy 1
assert_owner 1
