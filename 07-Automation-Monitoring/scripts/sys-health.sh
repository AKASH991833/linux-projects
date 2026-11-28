#!/usr/bin/env bash
# sys-health.sh - One-shot server health report with simple thresholds.
# Safe to run as any user; a few checks give more detail as root.
# Usage: ./sys-health.sh [--warn-disk PCT] [--crit-disk PCT]
set -uo pipefail

WARN_DISK=85
CRIT_DISK=95
while [[ $# -gt 0 ]]; do
  case "$1" in
    --warn-disk) WARN_DISK="$2"; shift 2 ;;
    --crit-disk) CRIT_DISK="$2"; shift 2 ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
done

status=OK
note() { printf '%-28s %s\n' "$1:" "$2"; }
flag() { status=ATTENTION; echo "  !! $*"; }

echo "================ SERVER HEALTH REPORT ================"
echo "Host: $(hostname)    Date: $(date '+%F %T %Z')"
echo

echo "-- System --"
note "Kernel" "$(uname -sr)"
note "Uptime" "$(uptime -p 2>/dev/null || uptime)"
note "Load average" "$(cut -d' ' -f1-3 /proc/loadavg) (CPUs: $(nproc))"
LOAD1=$(cut -d' ' -f1 /proc/loadavg)
if awk -v l="$LOAD1" -v c="$(nproc)" 'BEGIN{exit !(l > c*2)}'; then
  flag "1-min load ($LOAD1) is more than 2x CPU count"
fi

echo
echo "-- Memory --"
free -h
MEM_AVAIL_PCT=$(awk '/MemAvailable/{a=$2} /MemTotal/{t=$2} END{printf "%.0f", a/t*100}' /proc/meminfo)
[[ "$MEM_AVAIL_PCT" -lt 10 ]] && flag "only ${MEM_AVAIL_PCT}% memory available"

echo
echo "-- Disk usage (thresholds: warn ${WARN_DISK}%, crit ${CRIT_DISK}%) --"
df -hP -x tmpfs -x devtmpfs -x overlay 2>/dev/null | awk 'NR==1 || $1 ~ /^\//'
while read -r use mount; do
  pct=${use%\%}
  [[ "$pct" -ge "$CRIT_DISK" ]] && flag "CRITICAL: $mount at ${pct}%"
  [[ "$pct" -ge "$WARN_DISK" && "$pct" -lt "$CRIT_DISK" ]] && flag "WARNING: $mount at ${pct}%"
done < <(df -P -x tmpfs -x devtmpfs -x overlay 2>/dev/null | awk 'NR>1 && $1 ~ /^\// {print $5, $6}')

echo
echo "-- Top 5 processes by memory --"
ps -eo pid,user,%mem,%cpu,comm --sort=-%mem | head -6

echo
echo "-- Failed systemd services --"
if command -v systemctl >/dev/null && systemctl list-units >/dev/null 2>&1; then
  FAILED=$(systemctl --failed --no-legend --plain 2>/dev/null | wc -l)
  systemctl --failed --no-legend --plain 2>/dev/null || true
  [[ "$FAILED" -gt 0 ]] && flag "$FAILED failed service(s)"
else
  echo "(systemd not available here)"
fi

echo
echo "-- Recent SSH failures (last 24h, if log is readable) --"
for LOG in /var/log/secure /var/log/auth.log; do
  if [[ -r "$LOG" ]]; then
    grep -c 'Failed password' "$LOG" 2>/dev/null | xargs -I{} echo "  {} failed-password lines in $LOG (all time in file)"
    break
  fi
done

echo
echo "================ RESULT: $status ================"
[[ "$status" == OK ]]
