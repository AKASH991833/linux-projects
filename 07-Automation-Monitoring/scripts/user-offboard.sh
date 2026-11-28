#!/usr/bin/env bash
# user-offboard.sh - Safely disable a leaving employee's account.
# Locks the account, kills sessions, archives the home directory, then removes
# the account but keeps the archive (policy: keep 90 days).
#
# Usage: sudo ./user-offboard.sh <username>
set -euo pipefail

[[ $# -eq 1 ]] || { echo "Usage: sudo $0 <username>"; exit 1; }
[[ $EUID -eq 0 ]] || { echo "Run as root (sudo)."; exit 1; }
USER_NAME="$1"
ARCHIVE_DIR="${ARCHIVE_DIR:-/backup/leaved-users}"

id "$USER_NAME" &>/dev/null || { echo "No such user: $USER_NAME"; exit 1; }

echo "Offboarding $USER_NAME ..."

# 1. Lock the password and expire the account right now.
usermod --lock "$USER_NAME"
chage --expiredate 1 "$USER_NAME" 2>/dev/null || true

# 2. End any live sessions.
pkill -KILL -u "$USER_NAME" 2>/dev/null && echo "  live sessions terminated" || echo "  no live sessions"

# 3. Remove sudo if present.
rm -f "/etc/sudoers.d/$USER_NAME"

# 4. Archive the home directory before deleting anything.
mkdir -p "$ARCHIVE_DIR"
ARCHIVE="$ARCHIVE_DIR/${USER_NAME}_$(date +%F).tar.gz"
tar -czf "$ARCHIVE" -C /home "$USER_NAME"
echo "  home archived to $ARCHIVE"

# 5. Remove the account and its home.
userdel --remove "$USER_NAME"
echo "  account removed"

echo "Done. Keep $ARCHIVE for 90 days, then delete per data policy."
