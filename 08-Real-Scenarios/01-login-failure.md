# Ticket 01: "Rahul cannot log in to Server-01"

**Symptom:** user `rsharma` gets "Permission denied" over SSH.

**Diagnosis (in order):**

```bash
# 1. Does the account exist and is it unlocked?
sudo passwd -S rsharma          # L = locked, P = usable
sudo chage -l rsharma | head -4 # expired password or account?

# 2. What did sshd say?
sudo journalctl -u sshd --since '-30 min' | grep rsharma

# 3. Is he in the allowed group? (our sshd_config has AllowGroups sshusers)
id rsharma
```

**Root cause found:** account created yesterday but never added to `sshusers`,
so sshd rejected a valid password ("User rsharma not allowed because not in
any group").

**Fix:**

```bash
sudo usermod -aG sshusers rsharma
```

**Prevention:** onboarding must do this every time, so it moved into
[user-onboard.sh](../07-Automation-Monitoring/scripts/user-onboard.sh).
Ticket closed in 10 minutes; the script means it never repeats.
