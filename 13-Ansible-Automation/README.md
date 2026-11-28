# 13 - Ansible Automation (role-based)

The full ABC Technologies baseline as proper Ansible **roles** — the structure
used in real infrastructure teams. This builds on the single-playbook version
in [07-Automation-Monitoring/ansible/](../07-Automation-Monitoring/ansible/)
and splits it into one role per concern:

```
site.yml                  # applies the roles in order
inventory.ini             # Server-01 + Server-02 (lab IPs)
group_vars/all.yml        # packages, departments, admin users, backup hour
roles/
  common/                 # baseline packages, firewalld (ssh/http/https), chrony
  users/                  # department groups, sshusers group, admin accounts (keys only)
  sshd/                   # hardened sshd_config (validated by sshd -t), banner, SELinux enforcing
  backup/                 # /opt/abc-scripts, nightly cron, abc-backup systemd timer
```

## Run it

```bash
# On the lab (Server-01 + Server-02 from 01-Server-Installation):
ansible-playbook -i inventory.ini site.yml

# On a single test machine (localhost):
printf '[servers]\nlocalhost ansible_connection=local\n' > /tmp/inv-local.ini
ansible-playbook -i /tmp/inv-local.ini site.yml
```

Needs `ansible-core` and the `ansible.posix` collection
(`ansible-galaxy collection install ansible.posix`).

## Design notes

- **No duplicated code**: the backup role copies the scripts from their source
  of truth in `06-Backup-Recovery/scripts/` and `07-Automation-Monitoring/scripts/`
  (Ansible resolves the relative paths from the playbook directory).
- **No secrets in the repo**: admin accounts are created with locked passwords;
  SSH access is by key, via the `sshusers` group that the hardened
  `sshd_config` requires.
- **Idempotent**: run it twice — the second run reports `changed=0`. Proven
  for real on RHEL 9.8; see the capture below.
- The sshd role validates the config with `sshd -t` before restarting, so a
  bad config can never cut off remote access.

## Tested for real

Applied to a real RHEL 9.8 server (AWS EC2 free tier), twice, to prove
idempotency: [run 1 + run 2 capture](../RHEL-Test/raw/27-ansible-roles.txt).
