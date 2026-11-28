# 03 - Storage Management

## Goal

Partition disks, build LVM so storage can grow without downtime, mount
filesystems permanently, and know what to do when a disk fills up.

## Practice without a spare disk (runs anywhere, no root)

[disk-image-practice.sh](scripts/disk-image-practice.sh) turns a plain file
into a pretend disk and really partitions it: GPT table, two partitions, FAT
on one, ext4 on the other. Everything below in the screenshot actually ran:

![partitioning a disk image](screenshots/disk-image-partition.png)

Raw capture: [../Screenshots/raw/03-disk-image-partition.txt](../Screenshots/raw/03-disk-image-partition.txt)

```bash
bash scripts/disk-image-practice.sh my-disk.img 512   # 512 MB practice disk
```

## LVM on the real second disk (Server-01)

Physical volume -> volume group -> logical volumes, matching the plan from
[01-Server-Installation](../01-Server-Installation/):

```bash
sudo bash scripts/lvm-setup.sh --apply     # pv /dev/sdb, vg_data, lv_shared 10G, lv_backup 20G
```

Then persist the mounts in /etc/fstab (use UUIDs from `sudo blkid`):

```
/dev/vg_data/lv_shared  /srv/company-data  xfs  defaults  0 0
/dev/vg_data/lv_backup  /backup            xfs  defaults  0 0
```

`sudo mount -a` and check with `findmnt`.

## Growing storage later (the reason for LVM)

Sales needs 5 GB more on /srv/company-data:

```bash
sudo lvextend -L +5G /dev/vg_data/lv_shared
sudo xfs_growfs /srv/company-data      # online, no unmount, no downtime
```

## Disk full at 2 AM: the triage

The real ticket, with a real run, is
[Scenario 02](../08-Real-Scenarios/02-disk-100-percent.md). Short version:

```bash
df -h                                  # which mount is full?
sudo du -h --max-depth=2 / | sort -rh | head     # which directory?
sudo find / -xdev -type f -size +100M -ls        # which giant files?
# delete only after you know WHAT the file is; vacuum journald if it is the journal:
sudo journalctl --vacuum-size=200M
```

## Commands this phase uses daily

`lsblk`, `fdisk -l`, `sfdisk`, `mkfs.xfs`, `mkfs.ext4`, `blkid`, `pvcreate`,
`vgcreate`, `lvcreate`, `lvextend`, `xfs_growfs`, `mount`, `findmnt`, `df`,
`du`, `lvs`, `vgs`, `pvs`.
