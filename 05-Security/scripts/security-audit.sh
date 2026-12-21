#!/usr/bin/env bash
# security-audit.sh - Read-only security audit with a score out of 100.
# Safe on any Linux; designed for Rocky Linux 9. Changes nothing.
# Usage: ./security-audit.sh        (more checks pass when run with sudo)
set -uo pipefail

PASS=0; FAIL=0; WARN=0
ok()   { PASS=$((PASS+1)); printf '  [PASS] %s\n' "$1"; }
bad()  { FAIL=$((FAIL+1)); printf '  [FAIL] %s\n' "$1"; }
warn() { WARN=$((WARN+1)); printf '  [WARN] %s\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

echo "=========== ABC TECHNOLOGIES SECURITY AUDIT ==========="
echo "Host: $(hostname)   $(date '+%F %T')"
echo

echo "1. SSH"
SSHD_CFG=/etc/ssh/sshd_config
if [[ -r $SSHD_CFG ]]; then
  grep -Eqi '^\s*PermitRootLogin\s+no'            $SSHD_CFG && ok "root SSH login disabled"      || bad "PermitRootLogin is not 'no'"
  grep -Eqi '^\s*PasswordAuthentication\s+no'     $SSHD_CFG && ok "password auth off (keys only)" || warn "PasswordAuthentication not 'no' (ok during migration)"
  grep -Eqi '^\s*MaxAuthTries\s+[1-4]\b'          $SSHD_CFG && ok "MaxAuthTries <= 4"             || warn "MaxAuthTries not limited"
  grep -Eqi '^\s*X11Forwarding\s+no'              $SSHD_CFG && ok "X11 forwarding off"            || warn "X11Forwarding not disabled"
else
  warn "cannot read $SSHD_CFG"
fi

echo "2. Firewall"
if have firewall-cmd; then
  firewall-cmd --state >/dev/null 2>&1 && ok "firewalld running" || bad "firewalld installed but not running"
  ZONES=$(firewall-cmd --get-active-zones 2>/dev/null | head -1)
  [[ -n "$ZONES" ]] && ok "active zone: $ZONES"
elif have ufw; then
  ufw status 2>/dev/null | grep -i 'Status: active' >/dev/null && ok "ufw active" || bad "ufw not active"
else
  warn "no firewalld/ufw found"
fi

echo "3. SELinux / AppArmor"
if have getenforce; then
  MODE=$(getenforce 2>/dev/null)
  [[ "$MODE" == Enforcing ]] && ok "SELinux Enforcing" || bad "SELinux is $MODE (want Enforcing)"
elif [[ -d /sys/kernel/security/apparmor ]]; then
  ok "AppArmor present"
else
  warn "no MAC system detected"
fi

echo "4. Accounts"
EMPTY=$(awk -F: '($2==""){print $1}' /etc/shadow 2>/dev/null)
if [[ -z "$EMPTY" ]]; then ok "no empty passwords"; else bad "empty password: $EMPTY"; fi
UID0=$(awk -F: '($3==0 && $1!="root"){print $1}' /etc/passwd)
if [[ -z "$UID0" ]]; then ok "only root has UID 0"; else bad "extra UID-0 accounts: $UID0"; fi
if [[ -r /etc/login.defs ]]; then
  MAXD=$(awk '/^PASS_MAX_DAYS/{print $2}' /etc/login.defs)
  [[ -n "$MAXD" && "$MAXD" -le 90 ]] && ok "password max days = $MAXD" || warn "PASS_MAX_DAYS is ${MAXD:-unset} (want <= 90)"
fi

echo "5. SUID / world-writable sweep (top hits only)"
SUID_N=$(find / -xdev -type f -perm -4000 2>/dev/null | wc -l)
echo "  SUID files on system: $SUID_N (review unusual ones: find / -xdev -perm -4000)"
WW=$(find /tmp /var/tmp -xdev -type f -perm -0002 ! -type l 2>/dev/null | head -5)
if [[ -z "$WW" ]]; then ok "no world-writable files in /tmp and /var/tmp"; else warn "world-writable files: $WW"; fi

echo "6. Updates"
if have dnf; then
  N=$(dnf -q check-update --security 2>/dev/null | grep -c '\.' || true)
  [[ "$N" -eq 0 ]] && ok "no pending security updates" || warn "$N security update line(s) pending - see 10-Patch-Management"
elif have apt-get; then
  N=$(apt-get -s upgrade 2>/dev/null | grep -c '^Inst' || true)
  [[ "$N" -eq 0 ]] && ok "system fully updated" || warn "$N package(s) upgradable"
fi

echo "7. Listening services"
echo "  Open listeners:"
ss -tuln 2>/dev/null | awk 'NR>1{printf "    %-6s %s\n", $1, $5}' | head -10

echo
TOTAL=$((PASS+FAIL+WARN))
SCORE=$(( TOTAL ? PASS*100/TOTAL : 0 ))
echo "=================== SCORE: $SCORE/100 (pass $PASS, warn $WARN, fail $FAIL) ==================="
