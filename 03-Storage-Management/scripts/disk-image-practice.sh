#!/usr/bin/env bash
# disk-image-practice.sh - Practice partitioning WITHOUT a spare disk and
# WITHOUT root: we partition a plain file as if it were a disk.
# Everything here really runs; only 'mount' needs root, so we stop before it.
set -euo pipefail

IMG="${1:-practice-disk.img}"
SIZE_MB="${2:-512}"

# The image plus the two extracted partition files need about 1.5x SIZE_MB of
# real space. Check the target directory BEFORE writing - on Ubuntu /tmp is a
# small tmpfs (half your RAM), so a 512MB image does not fit there even when
# the root disk has gigabytes free. (Found the hard way on a live EC2 test.)
IMG_DIR=$(dirname -- "$IMG")
NEED_KB=$(( SIZE_MB * 1536 ))   # 1.5x, in KB
read -r FSTYPE AVAIL_KB <<< "$(df -kT "$IMG_DIR" | awk 'NR==2{print $2, $5}')"
if [[ "$AVAIL_KB" -lt "$NEED_KB" ]]; then
  echo "ERROR: '$IMG_DIR' (${FSTYPE}) has only $((AVAIL_KB/1024))MB free; need about $((NEED_KB/1024))MB." >&2
  if [[ "$FSTYPE" == "tmpfs" ]]; then
    echo "'$IMG_DIR' is tmpfs (RAM-backed, tiny by design). Re-run with the image in your home dir:" >&2
    echo "  bash $0 ~/${IMG##*/} $SIZE_MB" >&2
  fi
  exit 1
fi

echo "== 1. Create a ${SIZE_MB}MB file to act as a disk =="
truncate -s "${SIZE_MB}M" "$IMG"
ls -lh "$IMG"

echo
echo "== 2. Partition it: 128MB EFI-style p1, rest as Linux p2 (GPT) =="
sfdisk "$IMG" <<PARTS
label: gpt
size=128M, type=U, name=boot-practice
type=L, name=data-practice
PARTS

echo
echo "== 3. Read the partition table back =="
fdisk -l "$IMG"

echo
echo "== 4. Make filesystems on the partitions (offset trick, no root) =="
P1_START=$(sfdisk -J "$IMG" | python3 -c "import json,sys;print(json.load(sys.stdin)['partitiontable']['partitions'][0]['start'])")
P2_START=$(sfdisk -J "$IMG" | python3 -c "import json,sys;print(json.load(sys.stdin)['partitiontable']['partitions'][1]['start'])")
P2_SIZE=$(sfdisk -J "$IMG" | python3 -c "import json,sys;print(json.load(sys.stdin)['partitiontable']['partitions'][1]['size'])")
dd if="$IMG" of=p1.img bs=512 skip="$P1_START" count=262144 status=none
dd if="$IMG" of=p2.img bs=512 skip="$P2_START" count="$P2_SIZE" status=none
mkfs.vfat p1.img >/dev/null && echo "p1.img: FAT filesystem created"
mkfs.ext4 -q -F p2.img && echo "p2.img: ext4 filesystem created"
file p1.img p2.img

echo
echo "Done. On a real server the last step would be (needs root):"
echo "  sudo mount -o loop p2.img /mnt/practice"
echo "Cleanup: rm -f $IMG p1.img p2.img"
