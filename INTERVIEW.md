# INTERVIEW.md: questions from this exact project

Short answers a fresher can defend because every one points at a file or
command in this repo.

**Q: How do you troubleshoot a server you cannot SSH into?**
Console first (VM console/iDRAC), then check if sshd listens (`ss -tuln | grep 22`),
firewall (`firewall-cmd --list-all`), and whether the account is in
AllowGroups. See Ticket 01.

**Q: Disk is 100% full. Walk me through it.**
`df -h` to find the mount, `du --max-depth` to find the directory, `find
-size +100M` for the files. Truncate live logs, never delete a file a
process holds open. Add logrotate so it does not repeat. Ticket 02.

**Q: What is LVM and why use it?**
Physical volumes join a volume group; logical volumes are carved from it.
Benefit: grow a filesystem live with `lvextend` + `xfs_growfs`, no downtime.
Folder 03.

**Q: Difference between cron and systemd timers?**
Both schedule jobs. Timers add per-job logs in the journal, dependencies,
and `Persistent=true` to catch up missed runs. Folder 07 has the same
backup both ways.

**Q: How would you secure SSH?**
Key-only auth, PermitRootLogin no, AllowGroups, MaxAuthTries, fail2ban on
top. Full file: 05-Security/configs/sshd_config.

**Q: SELinux is blocking your app. What do you do?**
Read the denial: `ausearch -m avc -ts recent`. Allow the one action with a
boolean (`setsebool -P`) or fix context (`restorecon`). Never setenforce 0.
Folder 05.

**Q: How do you design backups?**
3-2-1 thinking on a small scale: nightly tar incrementals after a weekly
full, rsync snapshots to a second server, retention, and a scheduled
RESTORE TEST. Folder 06, and the drill script is the part I am proudest of.

**Q: A service fails on boot. Where do you look?**
`systemctl status <svc>`, `journalctl -u <svc> -b`, config test tools
(`nginx -t`, `sshd -t`), then fstab/mount issues if it depends on a disk.

**Q: How do you add 50 users with department-based access?**
Script it: one group per department, setgid 2770 directories so files
inherit the group, users added to their group, ACLs for exceptions.
Ticket 10 plus user-onboard.sh.

**Q: What is the difference between a full and incremental backup?**
Full copies everything; incremental copies what changed since the last
backup (tar tracks it with a snapshot file). Fast nights, small archives;
restore applies full + incrementals in order. Real runs in folder 06.

**Q: Your monitoring says the site is down. First three commands?**
`curl -v` from a client, `systemctl status nginx httpd` on the server,
`ss -tuln` to see what listens. Ticket 03.

**Q: How do you keep servers patched?**
dnf-automatic in download-only mode, security updates in a Sunday window,
canary server first, `dnf history undo` as the rollback. Folder 10.
