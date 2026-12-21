#!/usr/bin/env bash
# Disposable GitHub-hosted KVM runner only. No user machines, SSH keys or cloud accounts.
set -euo pipefail
[[ ${GITHUB_ACTIONS:-} == true && ${RUNNER_ENVIRONMENT:-} == github-hosted && -c /dev/kvm ]]
profile=${1:?pair or identity}
case "$profile" in
  identity) labels=(ipa client);;
  pair) labels=(lb1 lb2);;
  *) exit 2;;
esac
dir=$(mktemp -d)
cleanup() {
  set +e
  for pidfile in "$dir"/*.pid; do
    [[ -s $pidfile ]] && kill "$(cat "$pidfile")"
  done
  sudo virsh net-destroy abc-ci
  rm -rf "$dir"
}
trap cleanup EXIT
cat >"$dir/net.xml" <<XML
<network>
  <name>abc-ci</name>
  <forward mode='nat'/>
  <bridge name='abcbr'/>
  <domain name='lab.test' localOnly='yes'/>
  <dns>
    <host ip='192.168.56.11'><hostname>${labels[0]}.lab.test</hostname></host>
    <host ip='192.168.56.12'><hostname>${labels[1]}.lab.test</hostname></host>
  </dns>
  <ip address='192.168.56.1' netmask='255.255.255.0'>
    <dhcp>
      <range start='192.168.56.100' end='192.168.56.200'/>
      <host mac='52:54:00:aa:00:11' ip='192.168.56.11'/>
      <host mac='52:54:00:aa:00:12' ip='192.168.56.12'/>
    </dhcp>
  </ip>
</network>
XML
sudo virsh net-create "$dir/net.xml"
url=https://download.rockylinux.org/pub/rocky/9/images/x86_64
image=Rocky-9-GenericCloud-Base.latest.x86_64.qcow2
curl --retry 3 -fsSL "$url/$image" -o "$dir/image"
curl --retry 3 -fsSL "$url/CHECKSUM" -o "$dir/checksum"
hash=$(awk -v f="($image)" '$2==f && $1=="SHA256" {print $4}' "$dir/checksum")
echo "$hash  $dir/image" | sha256sum -c -
ssh-keygen -q -t ed25519 -N '' -f "$dir/lab"
eval "$(ssh-agent -s)"
ssh-add "$dir/lab"
for i in 0 1; do
  suffix=$((11+i))
  node=${labels[i]}.lab.test
  mac="52:54:00:aa:00:$suffix"
  echo "instance-id: $node" > "$dir/meta"
  cat > "$dir/user" <<CLOUD
#cloud-config
fqdn: $node
hostname: ${labels[i]}
prefer_fqdn_over_hostname: true
users:
  - name: sysadmin
    shell: /bin/bash
    groups: [wheel]
    sudo: ALL=(ALL) NOPASSWD:ALL
    ssh_authorized_keys:
      - $(cat "$dir/lab.pub")
CLOUD
  cat > "$dir/network" <<NET
version: 2
ethernets:
  labnic:
    match:
      macaddress: "$mac"
    set-name: labnic
    addresses: [192.168.56.$suffix/24]
    gateway4: 192.168.56.1
    nameservers:
      addresses: [192.168.56.1]
NET
  cp /usr/share/OVMF/OVMF_VARS_4M.fd "$dir/vars$i"
  cloud-localds --network-config="$dir/network" "$dir/seed$i" "$dir/user" "$dir/meta"
  qemu-img create -f qcow2 -F qcow2 -b "$dir/image" "$dir/root$i" 16G
  sudo ip tuntap add dev "abc$i" mode tap user "$(id -u)"
  sudo ip link set "abc$i" master abcbr
  sudo ip link set "abc$i" up
  sudo runuser -u "$(id -un)" -g kvm -- qemu-system-x86_64 -enable-kvm -cpu host -m 3328 -smp 2 \
    -machine q35 -display none -monitor "unix:$dir/control$i,server,nowait" -daemonize -pidfile "$dir/$i.pid" -serial "file:$dir/log$i" \
    -drive if=pflash,format=raw,unit=0,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
    -drive "if=pflash,format=raw,unit=1,file=$dir/vars$i" \
    -drive "file=$dir/root$i,format=qcow2,if=virtio" -drive "file=$dir/seed$i,format=raw,if=virtio" \
    -netdev "tap,id=lan,ifname=abc$i,script=no,downscript=no" -device "virtio-net-pci,netdev=lan,mac=$mac"
done
mkdir -p ~/.ssh
for i in 0 1; do
  host=192.168.56.$((11+i))
  ready=0
  for _ in {1..23}; do
    if ssh -oConnectTimeout=3 -oBatchMode=yes -oStrictHostKeyChecking=accept-new "sysadmin@$host" 'cloud-init status --wait; sudo -n true' 2>"$dir/ssh$i"; then
      ready=1; break
    fi
    sleep 3
  done
  if [[ $ready != 1 ]]; then
    cat "$dir/ssh$i"
    ip -br addr
    ip neigh show dev abcbr
    tail -35 "$dir/log$i"
    if [[ -S "$dir/control$i" ]]; then
      echo "screendump $dir/screen.ppm" | socat -t2 - "UNIX-CONNECT:$dir/control$i" >/dev/null
      tesseract "$dir/screen.ppm" stdout || true
    fi
    exit 1
  fi
  ssh "sysadmin@$host" 'hostname -f; ip -br address; getent hosts mirrors.rockylinux.org; printf "\ntimeout=10\nminrate=50000\n" | sudo tee -a /etc/dnf/dnf.conf'
done
inv="$dir/inventory.ini"
if [[ $profile == pair ]]; then
  iface=$(ssh sysadmin@192.168.56.11 "ip route show default | awk '{print \$5;exit}'")
  sed "s/enp0s8/$iface/g" 13-Ansible-Automation/lab.example.ini > "$inv"
  diagnostics() {
    for host in 192.168.56.11 192.168.56.12; do
      ssh "sysadmin@$host" 'ip -br addr; sudo firewall-cmd --list-all; sudo journalctl -b -u keepalived -n 35 --no-pager; sudo ausearch -m AVC -ts recent | tail -16' || true
    done
    ip neigh show dev abcbr
  }
  trap diagnostics ERR
  bash lab.sh pair "$inv" --apply
  check_owner() {
    local active=$1 standby=$2
    for _ in {1..22}; do
      if ssh "sysadmin@192.168.56.$active" "ip -4 addr show | grep -F '192.168.56.20/'" &&
         ssh "sysadmin@192.168.56.$standby" "! ip -4 addr show | grep -F '192.168.56.20/'" &&
         curl --noproxy '*' --max-time 3 -fsS http://192.168.56.20:8080/; then
        echo "VM $active owns the VIP and serves HTTP"
        return 0
      fi
      sleep 2
    done
    return 1
  }
  check_owner 11 12
  ssh sysadmin@192.168.56.11 'sudo systemctl stop haproxy'
  check_owner 12 11
  ssh sysadmin@192.168.56.11 'sudo systemctl start haproxy'
  check_owner 11 12
  ssh sysadmin@192.168.56.11 'sudo systemctl is-active abc-backup.timer && sudo /opt/abc-scripts/backup.sh full && sudo /opt/abc-scripts/restore-drill.sh'
else
  sed -e '/^\[servers\]/,/^\[ipaservers\]/{ /^\[ipaservers\]/!d; }' \
      -e 's/56.21$/56.11/;s/56.22$/56.12/' 13-Ansible-Automation/lab.example.ini > "$inv"
  umask 077
  printf 'ipaadmin_password: "Aa1%s"\nipadm_password: "Aa2%s"\n' "$(openssl rand -hex 20)" "$(openssl rand -hex 20)" > "$dir/secret.yml"
  ansible-playbook -i "$inv" 19-Identity-FreeIPA/cluster.yml -e "@$dir/secret.yml"
fi
