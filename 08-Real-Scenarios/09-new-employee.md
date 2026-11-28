# Ticket 09: "New employee joins Monday: Rahul Sharma, IT"

**Symptom:** HR mail: account needed before Monday 9 AM, with sudo (IT role).

**Fix: one command, every step standard:**

```bash
sudo ~/linux-projects/07-Automation-Monitoring/scripts/user-onboard.sh \
    rsharma "Rahul Sharma" it --sudo
```

The script creates the account, puts him in the `it` group, sets a random
first password that expires at first login (90-day rotation), prepares
~/.ssh with correct permissions, and grants sudo via
/etc/sudoers.d/rsharma (IT-only by policy; the script refuses sudo for
other departments on its own).

Then:

```bash
sudo usermod -aG sshusers rsharma     # SSH access group (05-Security)
# paste his public key into /home/rsharma/.ssh/authorized_keys
```

**Prevention:** onboarding is a script plus a checklist in
[../11-Runbooks-SOP/new-employee.md](../11-Runbooks-SOP/new-employee.md),
so Monday does not depend on who is in office.
