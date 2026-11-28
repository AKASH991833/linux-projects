# Ticket 06: "Thousands of SSH failures in the log"

**Symptom:** log-watch flags 4,000 "Failed password" lines overnight.

**Diagnosis:**

```bash
sudo journalctl -u sshd --since yesterday | grep -i failed | \
  awk '{print $(NF-3)}' | sort | uniq -c | sort -rn | head   # who is attacking?
sudo fail2ban-client status sshd                             # are bans working?
sudo lastb | head                                            # any success after failures?
sudo last | head                                             # confirm no unknown login
```

**Root cause:** internet-facing SSH on port 22 attracts bots. Key-only auth
(see [../05-Security/configs/sshd_config](../05-Security/configs/sshd_config))
means password guesses can never succeed; the noise was expected background
radiation, not a breach. Confirmed: zero successful logins from unknown IPs.

**Fix:** no incident. fail2ban was already banning after 3 tries.

**Prevention (already in this project):** PasswordAuthentication no,
AllowGroups sshusers, fail2ban jail, and if the box must face the internet,
moving SSH to a non-standard port plus the firewall rich-rule in
[../05-Security/](../05-Security/). Review `lastb` weekly in the Friday
security sweep.
