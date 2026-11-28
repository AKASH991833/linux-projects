# DR Runbook — restoring /srv/abc-data

Assumed disaster: RHEL VM lost (EBS gone). We rebuild from the OFFSITE repo
on the Ubuntu VM. Tested path on 2026-11-28 (restore drill, raw/41).

## 1. New RHEL 9.8 box up, restic installed

```bash
sudo dnf install -y restic
```

## 2. Place the repo password

The repo is encrypted; without the password the data is unrecoverable.

```bash
sudo install -m 600 /dev/null /root/.restic-pass
sudoedit /root/.restic-pass   # paste the restic password (stored offline)
```

## 3. Point at the offsite repo

```bash
export RESTIC_PASSWORD_FILE=/root/.restic-pass
SFTP_CMD="ssh ubuntu@<ubuntu-ip> -i /root/.ssh/log-tunnel -s sftp"
restic -r sftp:ubuntu@<ubuntu-ip>:/home/ubuntu/restic-repo \
  -o sftp.command="$SFTP_CMD" snapshots
```

(If the log-tunnel key is lost with the VM: any key authorized on the Ubuntu
VM works; the repo itself needs only the restic password.)

## 4. Restore

```bash
sudo mkdir -p /srv/dr-restore
sudo restic -r sftp:ubuntu@<ubuntu-ip>:/home/ubuntu/restic-repo \
  -o sftp.command="$SFTP_CMD" restore latest --target /srv/dr-restore
sudo cp -a /srv/dr-restore/srv/abc-data/. /srv/abc-data/
```

## 5. Verify

```bash
restic -r ... check          # repo integrity
diff -r /srv/dr-restore/srv/abc-data /srv/abc-data
```

## 6. Rebuild the local repo for future backups

```bash
sudo restic -r /srv/restic-repo init   # same password
# then resume abc-backup.sh (it copies local -> offsite again)
```

RTO target for this dataset: minutes. RPO: last abc-backup.sh run (daily).
