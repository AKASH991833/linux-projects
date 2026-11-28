# SOP: Any change to /etc/fstab

A bad fstab line can stop a server from booting or silently skip a mount
(see [Ticket 11](../08-Real-Scenarios/11-backup-failure.md)). Every fstab
edit follows this:

1. Backup first: `sudo cp /etc/fstab /etc/fstab.$(date +%F)`
2. Use UUIDs, not /dev/sdX names (disk letters move between boots):

   ```bash
   sudo blkid /dev/vg_data/lv_backup
   ```

3. Edit, then VERIFY before touching anything else:

   ```bash
   sudo findmnt --verify --verbose     # catches typos like 'defauts'
   sudo mount -a                       # mounts what is missing, NOW
   findmnt /backup                     # confirm the mount exists
   df -h /backup
   ```

4. If a mount still fails: `journalctl -xe | grep mount` tells you why.

**You know it worked when:** `findmnt` shows the mount and a reboot test
(`sudo systemctl reboot` in a maintenance window) brings it back.
