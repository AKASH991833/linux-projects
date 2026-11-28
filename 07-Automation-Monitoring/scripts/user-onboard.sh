#!/usr/bin/env bash
# user-onboard.sh - Create a new employee account the same way every time.
# ABC Technologies standard: per-department group, home quota note, SSH dir,
# expiring first password (must change at first login), sudo only for IT.
#
# Usage: sudo ./user-onboard.sh <username> "<Full Name>" <department> [--sudo]
# Example: sudo ./user-onboard.sh rsharma "Rahul Sharma" it --sudo
set -euo pipefail

[[ $# -ge 3 ]] || { echo "Usage: sudo $0 <username> \"<Full Name>\" <department> [--sudo]"; exit 1; }
[[ $EUID -eq 0 ]] || { echo "Run as root (sudo)."; exit 1; }

USER_NAME="$1"; FULL_NAME="$2"; DEPT="$3"; GRANT_SUDO="${4:-}"
SKEL_DIR="/etc/skel"
DEPTS="hr finance sales it operations"

case " $DEPTS " in
  *" $DEPT "*) ;;
  *) echo "Unknown department '$DEPT'. Valid: $DEPTS"; exit 1 ;;
esac

if id "$USER_NAME" &>/dev/null; then
  echo "User '$USER_NAME' already exists."; exit 1
fi

# 1. Department group (shared permissions per department).
getent group "$DEPT" >/dev/null || groupadd "$DEPT"

# 2. Create the account locked, with department as secondary group.
useradd --create-home --skel "$SKEL_DIR" --shell /bin/bash --comment "$FULL_NAME" \
        --groups "$DEPT" "$USER_NAME"

# 3. Random first password, expired immediately so the user must reset it.
FIRST_PW="$(openssl rand -base64 12)"
echo "$USER_NAME:$FIRST_PW" | chpasswd
chage --lastday 0 "$USER_NAME"          # force change at first login
chage --maxdays 90 --warndays 7 "$USER_NAME"   # password policy: 90 days

# 4. SSH directory with correct permissions.
install -d -m 700 -o "$USER_NAME" -g "$USER_NAME" "/home/$USER_NAME/.ssh"
install -m 600 -o "$USER_NAME" -g "$USER_NAME" /dev/null "/home/$USER_NAME/.ssh/authorized_keys"

# 5. Optional sudo (IT department only, by policy).
if [[ "$GRANT_SUDO" == "--sudo" ]]; then
  if [[ "$DEPT" != "it" ]]; then
    echo "Policy: only IT department gets sudo. Skipping sudo grant."
  elif ! command -v sudo >/dev/null 2>&1; then
    echo "sudo is not installed here (minimal container?). Skipping sudo grant."
  else
    echo "$USER_NAME ALL=(ALL) ALL" > "/etc/sudoers.d/$USER_NAME"
    chmod 440 "/etc/sudoers.d/$USER_NAME"
  fi
fi

echo "----------------------------------------"
echo "User created : $USER_NAME ($FULL_NAME)"
echo "Department   : $DEPT (group: $DEPT)"
echo "First password (expires at first login): $FIRST_PW"
echo "----------------------------------------"
echo "Hand the first password to the employee in person or by phone, never by chat."
