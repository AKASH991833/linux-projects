#!/usr/bin/env bash
# Restore the latest complete generation or a specified recovery point.
set -euo pipefail
exec python3 "$(dirname "$0")/recovery.py" restore "$@"
