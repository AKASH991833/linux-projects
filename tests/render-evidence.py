#!/usr/bin/env python3
"""Render a PNG from a raw terminal transcript; no test output is synthesized."""
from pathlib import Path
import sys
import textwrap

from PIL import Image, ImageDraw, ImageFont


def render(log: Path) -> None:
    title = "LINUX PROJECTS  /  VERIFICATION EVIDENCE"
    lines = [piece for line in log.read_text().splitlines()
             for piece in (textwrap.wrap(line, 99, subsequent_indent="  ",
                                         break_on_hyphens=False) or [""])]
    mono = ImageFont.truetype("DejaVuSansMono.ttf", 16)
    bold = ImageFont.truetype("DejaVuSansMono-Bold.ttf", 17)
    width, line_height = 1060, 24
    img = Image.new("RGB", (width, 128 + line_height * len(lines)), "#0e1726")
    draw = ImageDraw.Draw(img)
    draw.rectangle((0, 0, width, 54), fill="#1b2a40")
    for x, color in [(28, "#ef787e"), (49, "#f5bf68"), (70, "#66dca3")]:
        draw.ellipse((x, 22, x + 10, 32), fill=color)
    draw.text((101, 18), title, font=bold, fill="#f4f7fd")
    draw.text((30, 69), f"Transcript rendering  •  {log.name}",
              font=mono, fill="#a5c4ed")
    for i, line in enumerate(lines):
        ink = "#9aefbd" if "PASS" in line else "#e6eefb"
        draw.text((30, 101 + line_height * i), line, font=mono, fill=ink)
    img.save(log.with_suffix(".png"), optimize=True)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit("Usage: python3 tests/render-evidence.py LOG.txt [LOG.txt ...]")
    for raw in sys.argv[1:]:
        render(Path(raw))
