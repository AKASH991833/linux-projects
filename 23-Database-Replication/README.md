# Database replication + backup: MariaDB master on RHEL, replica on Ubuntu (real, live)

One database is a single point of failure. This section runs a real
master-replica pair across the two lab VMs and proves replication with a live
write, then adds automated backups with a restore test. Everything free:
MariaDB from the distro repos, no managed DB, no card.

Proof captures: [../RHEL-Test/raw/49-db-replication.txt](../RHEL-Test/raw/49-db-replication.txt)
and [../RHEL-Test/raw/50-db-backup-restore.txt](../RHEL-Test/raw/50-db-backup-restore.txt).

## How it works

```
 RHEL VM (master)                                Ubuntu VM (replica)
 mariadbd server_id=1                            mariadbd server_id=2, read_only=1
 binlog (ROW) on 127.0.0.1:3306                  slave IO thread pulls binlog events
        ^                                         from 127.0.0.1:3307 (GTID slave_pos)
        |                                                |
        +---- db-tunnel.service: ssh -R 3307:127.0.0.1:3306 ----+
             (the security group blocks inbound 3306 between the
              VMs, so replication rides the existing SSH path -
              same pattern as central logging, HA and LDAP)
```

- `master-zz-replication.cnf` (RHEL, `/etc/my.cnf.d/`): `server_id=1`,
  `log_bin`, ROW binlog format, small 64M buffer pool for the 1GB box.
- `replica-zz-replication.cnf` (Ubuntu): `server_id=2`, `read_only=1` so app
  writes can't land on the replica by accident (proven in capture 49 step 5:
  the write is refused with ERROR 1290).
- `db-tunnel.service` (RHEL): reverse SSH tunnel carrying 3306 to the replica
  as its local 3307.
- Replica connects with `master_use_gtid=slave_pos` (GTID-based, no fragile
  file/position bookkeeping) and `master_ssl=0` (the Ubuntu 11.8 client wants
  TLS by default; the tunnel already encrypts, so SSL is off).
- Backups: `db-backup.sh` + `db-backup.service` + `db-backup.timer` run
  `mariadb-dump --single-transaction` nightly at 02:30 UTC into
  `/srv/backups/db/`. Restore test restored the dump into a scratch database
  and read the rows back (capture 50).

## Live proof highlights (capture 49)

1. Replica caught up, `Seconds_Behind_Master: 0`, both threads Yes.
2. `INSERT` on the RHEL master; the row was visible on the Ubuntu replica at
   the first poll (2s).
3. Direct write to the replica as an app user: refused, read_only works.

## Two bugs found by testing (kept honest)

- The SSH tunnel's connect to 3306 was silently denied by SELinux
  (dontaudit rule, zero AVCs - the giveaway was ssh logging
  `connect to 127.0.0.1 port 3306 failed: Permission denied`). Fixed by
  extending the custom `logtunnel` module to v1.3 with `mysqld_port_t`
  name_connect. Still Enforcing, never permissive.
- First replica bring-up hit a duplicate-key error because the seed dump and
  GTID start overlapped; the clean fix was `RESET SLAVE ALL`,
  `gtid_slave_pos=''` and letting the full binlog replay rebuild the replica.

## Try it

Master (RHEL): `sudo dnf install mariadb-server`, drop in
`master-zz-replication.cnf`, create the `repl` user and `shopdb`.
Replica (Ubuntu): `sudo apt install mariadb-server`, drop in
`replica-zz-replication.cnf`, run `db-tunnel.service` on the master, then
`CHANGE MASTER TO ... master_port=3307, master_use_gtid=slave_pos, master_ssl=0; START SLAVE;`
and watch `SHOW SLAVE STATUS\G`.
