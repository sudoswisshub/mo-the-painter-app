"""Writes the Lemon page: a whole lemon with a leaf and a round slice below it, with a peel ring, a core and
eight segments to color. The core and segments sit inside the peel; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/lemon.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
SX, SY = 300, 530  # the slice's middle


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def sector(inner, outer, index, count):
    """One wedge of the fruit, between two radii and two angles."""
    a0, a1 = 2 * math.pi * index / count, 2 * math.pi * (index + 1) / count
    def at(radius, a):
        return f"{SX + radius * math.cos(a):.1f} {SY + radius * math.sin(a):.1f}"
    return f"M{at(inner, a0)}L{at(outer, a0)}A{outer} {outer} 0 0 1 {at(outer, a1)}L{at(inner, a1)}A{inner} {inner} 0 0 0 {at(inner, a0)}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("lemon", "M100 230C140 90 460 90 500 230C460 370 140 370 100 230Z", None),
    ("leaf", "M300 126C300 78 350 48 410 58C400 108 360 133 300 126Z", None),
    ("peel", circle(SX, SY, 120), None),
    ("core", circle(SX, SY, 18), None),
]
for index in range(8):
    regions.append((f"segment{index + 1}", sector(18, 94, index, 8), None))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, _ in regions:
    if path:
        lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, path, outline in regions:
    if name != "bg":
        lines.append(f'<path d="{outline or path}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "lemon.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
