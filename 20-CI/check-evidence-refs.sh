#!/usr/bin/env bash
# Every RHEL-Test/raw/N-name reference in a README/CHANGELOG must exist on disk.
set -u
cd "$(dirname "$0")/.."
missing=0
for ref in $(grep -rhoE 'RHEL-Test/raw/[0-9]+[a-z0-9-]*' --include='*.md' . | sort -u); do
  file=$(ls ${ref}*.txt 2>/dev/null | head -1)
  if [ -z "$file" ]; then echo "MISSING: $ref"; missing=1; fi
done
count=$(ls RHEL-Test/raw/*.txt | wc -l)
echo "raw captures on disk: $count"
[ "$missing" -eq 0 ] && echo "all referenced evidence files exist" || exit 1
