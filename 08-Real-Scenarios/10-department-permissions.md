# Ticket 10: "Sales can read the Finance folder"

**Symptom:** 50 users on the company share, and a sales user opened
finance/payroll.xlsx.

**Root cause:** the share grew ad hoc: everything owned by one group, mode
755, so every department could read everything.

**Fix: the department model from this project:**

```bash
# one group per department, directory per department, setgid 2770:
for d in hr finance sales it operations; do
  sudo groupadd -f $d
  sudo mkdir -p /srv/company-data/$d
  sudo chown root:$d /srv/company-data/$d
  sudo chmod 2770 /srv/company-data/$d
done
# users join their department group:
sudo usermod -aG finance priya
# one-off exception WITHOUT opening the whole folder:
sudo setfacl -m u:rsharma:rx /srv/company-data/finance
```

Mode 2770 means: only the owning group enters, and new files inherit the
department group automatically (see the real run in
[../05-Security/screenshots/permissions-acl.png](../05-Security/screenshots/permissions-acl.png)).

**Verify:**

```bash
sudo -u priya ls /srv/company-data/sales     # must FAIL (she is finance)
sudo -u priya ls /srv/company-data/finance   # must work
namei -l /srv/company-data/finance           # walk the permission chain
```

**Prevention:** departments and groups come from
[user-onboard.sh](../07-Automation-Monitoring/scripts/user-onboard.sh);
quarterly permission review is a calendar SOP.
