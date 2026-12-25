# 05 - Security

## Goal

Make the servers hard to break into and easy to audit: SELinux, SSH keys only,
firewall rules, correct permissions, password policy, fail2ban, and an audit
script that scores the machine.

## The audit script

[security-audit.sh](scripts/security-audit.sh) is read-only: it checks SSH
settings, firewall state, SELinux, empty passwords, UID-0 accounts, SUID
files, pending security updates and open ports, then prints a score out of 100.

```bash
bash scripts/security-audit.sh        # more checks pass with sudo
```

## SSH hardening

Deploy [configs/sshd_config](configs/sshd_config): root login off, passwords
off (keys only), MaxAuthTries 3, only the `sshusers` group may log in.

```bash
sudo groupadd sshusers && sudo usermod -aG sshusers sysadmin
sudo cp configs/sshd_config /etc/ssh/sshd_config
sudo sshd -t && sudo systemctl reload sshd    # test BEFORE reload, always
```

## Password policy

```bash
# /etc/login.defs: PASS_MAX_DAYS 90, PASS_MIN_DAYS 1, PASS_WARN_AGE 7
sudo dnf install -y libpwquality
# /etc/security/pwquality.conf: minlen=12, dcredit=-1, ucredit=-1, ocredit=-1
sudo chage --maxdays 90 --warndays 7 rsharma     # per user
```

## Permissions, SUID/SGID, ACLs (real run)

The department share uses mode 2770: the `2` is setgid, so files created
inside inherit the department group, and members cannot read other
departments. ACLs add one-off exceptions without breaking the group model.

![permissions and ACLs](screenshots/permissions-acl.png)

Raw capture: [../Screenshots/raw/05-permissions-acl.txt](../Screenshots/raw/05-permissions-acl.txt)

Find dangerous SUID files (SUID = runs as the file's owner, often root):

```bash
sudo find / -xdev -type f -perm -4000 -ls
```

## fail2ban

[configs/jail.local](configs/jail.local): 3 failed SSH logins in 10 minutes
bans the IP for 1 hour when the firewall action works. On Debian/Ubuntu use the supplied jail with iptables installed. On RHEL with firewalld and ipset use the substitution below. Ensure the matching action file exists under /etc/fail2ban/action.d/ and its backend is running. Run `sudo fail2ban-client -t` before enabling. On an isolated lab host verify a test ban and unban in the firewall itself. A passing syntax check alone cannot confirm enforcement.

```bash
sudo dnf install -y epel-release && sudo dnf install -y fail2ban
sed 's/^banaction = iptables-multiport$/banaction = firewallcmd-ipset/' configs/jail.local | sudo tee /etc/fail2ban/jail.local >/dev/null
sudo fail2ban-client -t
sudo systemctl enable --now fail2ban
sudo fail2ban-client status sshd
```

## SELinux and firewalld on a real RHEL-family box

These outputs are from a live AlmaLinux 9.3 session (Rocky's twin in the
RHEL-9 family): a firewalld rule added and removed for real, then SELinux
status showing what you want on every production box:

![SELinux enforcing and firewalld on AlmaLinux 9](screenshots/rhel-selinux-firewalld.png)

Raw capture: [../Screenshots/raw/10-rhel-selinux-firewalld.txt](../Screenshots/raw/10-rhel-selinux-firewalld.txt)

```bash
getenforce                              # want: Enforcing
sudo ausearch -m avc -ts recent         # what was denied and why
sudo setsebool -P httpd_can_network_connect on   # let Nginx proxy (04)
sudo restorecon -Rv /var/www            # fix wrong file contexts
```

Never "fix" SELinux by disabling it. Read the denial, allow the one thing.

## Investigating failed logins

```bash
sudo journalctl -u sshd --since today | grep -i failed
sudo lastb | head                       # failed login attempts
sudo last | head                        # successful logins
```

The full unauthorized-access ticket is
[Scenario 06](../08-Real-Scenarios/06-unauthorized-access.md).
