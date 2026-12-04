#!/usr/bin/env bash
# Every RHEL-Test/raw/N-name reference in a README/CHANGELOG must exist on disk.
# References may be single ("raw/56") or ranges ("raw/46-47" = captures 46 and 47).
# (Ranges used to report false MISSING - fixed 2026-11-28, found by the
# Distro-Test matrix.)
set -u
cd "$(dirname "$0")/.." || exit 1
missing=0
check_one() { # $1 = raw path prefix like RHEL-Test/raw/46
  local file
  file=$(ls "$1"*.txt 2>/dev/null | head -1)
  if [ -z "$file" ]; then echo "MISSING: $1"; missing=1; fi
}
for ref in $(grep -rhoE 'RHEL-Test/raw/[0-9]+[a-z0-9-]*' --include='*.md' . | sort -u); do
  base=${ref##*/}
  if [[ "$base" =~ ^[0-9]+-[0-9]+$ ]]; then
    for n in $(seq "${base%-*}" "${base#*-}"); do
      check_one "RHEL-Test/raw/$n"
    done
  else
    check_one "$ref"
  fi
done
count=$(ls RHEL-Test/raw/*.txt | wc -l)
echo "raw captures on disk: $count"
[ "$missing" -eq 0 ] && echo "all referenced evidence files exist" || exit 1
