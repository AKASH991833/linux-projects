#!/usr/bin/env bash
# log-watch.sh - Scan key logs for errors in the last N minutes and report.
# Cron example (every 15 min): */15 * * * * /opt/abc-scripts/log-watch.sh
set -uo pipefail

MINUTES="${1:-60}"
SINCE="$(date -d "$MINUTES minutes ago" '+%F %T' 2>/dev/null || date -v-"${MINUTES}"M '+%F %T')"
PATTERN='error|failed|denied|segfault|panic|critical'
FOUND=0

report() {
  local name="$1"; shift
  local hits
  hits="$("$@" 2>/dev/null | grep -iE "$PATTERN" | tail -20)"
  if [[ -n "$hits" ]]; then
    FOUND=1
    echo "== $name: matches in recent entries =="
    echo "$hits"
    echo
  fi
}

echo "Log watch - last $MINUTES min (since $SINCE)"

if command -v journalctl >/dev/null && journalctl -n1 >/dev/null 2>&1; then
  report "journal (all units)" journalctl --since "$MINUTES minutes ago" -p warning..alert --no-pager
fi
for LOG in /var/log/messages /var/log/syslog /var/log/secure /var/log/auth.log; do
  [[ -r "$LOG" ]] && report "$LOG" tail -n 2000 "$LOG"
done
for LOG in /var/log/nginx/error.log /var/log/httpd/error_log /var/log/apache2/error.log; do
  [[ -r "$LOG" ]] && report "$LOG" tail -n 500 "$LOG"
done

[[ $FOUND -eq 1 ]] || echo "No errors found."
