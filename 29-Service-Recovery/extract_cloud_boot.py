#!/usr/bin/env python3
"""Extract matching boot files from the trusted Debian 13 genericcloud image."""

import argparse
from pathlib import Path
import re
import struct
import subprocess as sp
import tempfile


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("image", type=Path)
    p.add_argument("output", type=Path, help="fresh directory for a kernel/initramfs pair")
    a = p.parse_args()
    img = a.image.resolve(strict=True)
    out = a.output.resolve()
    out.mkdir(exist_ok=False)
    with tempfile.TemporaryDirectory(prefix=".cloud-image-", dir=out.parent) as temp:
        work = Path(temp)
        raw, part = work / "disk.raw", work / "root.raw"
        sp.run(["qemu-img", "convert", "-f", "qcow2", "-O", "raw", str(img), str(raw)],
               check=True)
        with raw.open("rb") as disk:
            disk.seek(512)
            header = disk.read(512)
            if header[:8] != b"EFI PART":
                raise ValueError("expected GPT on the official Debian genericcloud image")
            start, total, width = struct.unpack_from("<QII", header, 72)
            if total < 1 or not 128 <= width <= 4096:
                raise ValueError("unexpected partition layout")
            disk.seek(start * 512)
            entry = disk.read(width)
            if len(entry) != width or not any(entry[:16]):
                raise ValueError("GPT entry 1 is missing")
            first, last = struct.unpack_from("<QQ", entry, 32)
            offset, remaining = first * 512, (last - first + 1) * 512
            if not 0 < offset < offset + remaining <= raw.stat().st_size:
                raise ValueError("partition 1 is outside the disk")
            size = remaining
            disk.seek(offset)
            with part.open("wb") as fs:
                while remaining:
                    chunk = disk.read(min(1024 * 1024, remaining))
                    if not chunk:
                        raise ValueError("partition ended unexpectedly")
                    if not any(chunk):
                        fs.seek(len(chunk), 1)
                    else:
                        fs.write(chunk)
                    remaining -= len(chunk)
                fs.truncate(size)
        listing = sp.check_output(["debugfs", "-R", "ls -l /boot", str(part)], text=True)
        kernels = re.findall(r"vmlinuz-([0-9A-Za-z.+_-]+)\s*$", listing, re.M)
        paired = [x for x in kernels if f"initrd.img-{x}" in listing]
        if len(paired) != 1:
            raise ValueError("expected exactly one matching Debian kernel/initramfs pair")
        # Use predictable fixed names inside a fresh directory, so a user's
        # output directory spaces do not become debugfs command syntax.
        for name in ("vmlinuz", "initrd.img"):
            sp.run(["debugfs", "-R", f"dump /boot/{name}-{paired[0]} {name}", str(part)],
                   cwd=out, check=True)
            if not (out / name).is_file() or (out / name).stat().st_size < 1024:
                raise RuntimeError(f"missing or truncated {name}")
        print(f"Extracted Debian kernel and initramfs: {paired[0]}")


if __name__ == "__main__":
    main()
