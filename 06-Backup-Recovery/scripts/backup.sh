#!/usr/bin/env bash
# backup.sh full|inc|auto|list. See README for migration from legacy archives.
set -euo pipefail
exec python3 "$(dirname "$0")/recovery.py" backup "$@"
