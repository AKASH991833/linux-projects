#!/usr/bin/env bash
# Run from anywhere. Without an explicit --apply this never changes managed hosts.
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
inventory=${2:-$root/13-Ansible-Automation/lab.example.ini}
case "${1:-test}" in
  test)
    cd "$root"
    python3 -m unittest discover -s tests -v
    bash 20-CI/check-evidence-refs.sh
    exit ;;
  pair) play="$root/13-Ansible-Automation/pair.yml" ;;
  identity) play="$root/19-Identity-FreeIPA/cluster.yml" ;;
  *) echo "Use lab.sh test or lab.sh pair|identity INVENTORY [--apply]" >&2; exit 2 ;;
esac
[[ -s "$inventory" ]] || { echo 'Missing inventory' >&2; exit 2; }
args=(-i "$inventory" "$play")
ansible-playbook "${args[@]}" --syntax-check
ansible-playbook "${args[@]}" --list-hosts
[[ $# -lt 3 ]] && exit 0
[[ $# == 3 && $3 == --apply && ! "$inventory" -ef "$root/13-Ansible-Automation/lab.example.ini" ]] || exit 2
if [[ $1 == identity ]]; then
  : "${IPA_VAULT:?Set IPA_VAULT to your vault-encrypted YAML path}"
  grep '^\$ANSIBLE_VAULT;' "$IPA_VAULT" >/dev/null || exit 2
  args+=(--ask-vault-pass -e "@$IPA_VAULT")
fi
exec ansible-playbook "${args[@]}"
