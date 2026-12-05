#!/usr/bin/env python3
"""Draws simple placeholder card icons into assets/icons/ for every card that
has no icon yet. Never overwrites an existing file, so real artwork dropped in
with the same name (see docs/ICON_PROMPTS.md) always wins.

Run from the repo root: python3 tools/gen_placeholder_icons.py (needs Pillow).
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "icons"
S = 1024  # drawn at 2x, saved at 512
GOLD = (255, 214, 110, 255)
DARK = (28, 22, 18, 255)


def base(color):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((60, 60, S - 60, S - 60), fill=DARK, outline=color, width=26)
    d.ellipse((130, 130, S - 130, S - 130), fill=tuple(int(c * 0.35) for c in color[:3]) + (255,))
    return img, d


def pierce(d, c):
    for off in (-150, 0, 150):
        d.line((250, 512 + off, 780, 512 + off), fill=c, width=34)
        d.polygon([(800, 512 + off), (730, 470 + off), (730, 554 + off)], fill=c)
    d.line((470, 330, 470, 700), fill=DARK, width=30)


def crit(d, c):
    pts = []
    for i in range(10):
        r = 300 if i % 2 == 0 else 125
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((512 + r * math.cos(a), 512 + r * math.sin(a)))
    d.polygon(pts, fill=c)


def regen(d, c):
    d.rectangle((452, 262, 572, 762), fill=c)
    d.rectangle((262, 452, 762, 572), fill=c)


def magnet(d, c):
    d.arc((272, 262, 752, 742), 180, 360, fill=c, width=90)
    d.rectangle((272, 500, 362, 720), fill=c)
    d.rectangle((662, 500, 752, 720), fill=c)
    d.rectangle((272, 690, 362, 740), fill=(255, 90, 90, 255))
    d.rectangle((662, 690, 752, 740), fill=(90, 160, 255, 255))


def orbit(d, c):
    d.ellipse((262, 262, 762, 762), outline=c, width=22)
    d.ellipse((462, 462, 562, 562), fill=c)
    for a in (0, 120, 240):
        x = 512 + 250 * math.cos(math.radians(a - 30))
        y = 512 + 250 * math.sin(math.radians(a - 30))
        d.ellipse((x - 48, y - 48, x + 48, y + 48), fill=c)


def explosive(d, c):
    pts = []
    for i in range(16):
        r = 320 if i % 2 == 0 else 190
        a = i * math.pi / 8
        pts.append((512 + r * math.cos(a), 512 + r * math.sin(a)))
    d.polygon(pts, fill=c)
    d.ellipse((412, 412, 612, 612), fill=(255, 245, 200, 255))


ICONS = {
    "pierce": (pierce, (120, 200, 255, 255)),
    "crit": (crit, (255, 200, 60, 255)),
    "regen": (regen, (110, 220, 120, 255)),
    "magnet": (magnet, (220, 220, 230, 255)),
    "orbit": (orbit, (150, 220, 255, 255)),
    "explosive": (explosive, (255, 140, 50, 255)),
}

for name, (draw, color) in ICONS.items():
    path = OUT / f"{name}.png"
    if path.exists():
        continue
    img, d = base(color)
    draw(d, color)
    img.resize((512, 512), Image.LANCZOS).save(path)
    print("wrote", path.name)
