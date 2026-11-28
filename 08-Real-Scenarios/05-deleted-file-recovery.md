# Ticket 05: "Priya deleted records.txt from the HR share"

**Symptom:** /srv/company-data/hr/records.txt is gone, needed today.

**Diagnosis:**

```bash
# which backups should contain it? nightly incrementals since Sunday's full:
ls -lt /backup/*.tar.gz | head
# confirm before extracting anything:
tar -tzf /backup/server-01_inc_2026-11-27.tar.gz | grep hr/records.txt
```

**Root cause:** plain user mistake on the Samba share.

**Fix:**

```bash
mkdir -p /tmp/restore
tar -xzf /backup/server-01_inc_2026-11-27.tar.gz -C /tmp/restore \
    srv/company-data/hr/records.txt
sudo cp /tmp/restore/srv/company-data/hr/records.txt /srv/company-data/hr/
# put it back with the right ownership, not root:root:
sudo chown priya:hr /srv/company-data/hr/records.txt
```

**Prevention:** this worked because backups run nightly and restores are
drilled monthly (see [../06-Backup-Recovery/](../06-Backup-Recovery/)).
Optionally enable the Samba recycle VFS module so deletions move to a
.trash folder on the share for instant self-service recovery.
