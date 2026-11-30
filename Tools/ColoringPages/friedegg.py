"""Writes the Fried Egg page: an egg in a frying pan with a handle, and three curls of steam.
The egg and yolk sit inside the pan, so every outline is drawn whole; the steam is lines only.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/friedegg.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
PX, PY = 240, 400  # the pan's middle


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def at(x, y):
    """A point from the egg's own drawing, moved to the pan."""
    return f"{x - 275 + PX} {y - 340 + PY}"


egg = (f"M{at(200, 270)}C{at(230, 200)} {at(340, 190)} {at(380, 250)}C{at(430, 300)} {at(390, 410)} {at(320, 430)}"
       f"C{at(250, 450)} {at(180, 420)} {at(170, 370)}C{at(150, 330)} {at(170, 290)} {at(200, 270)}Z")

regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("handle", f"M{PX + 200} {PY - 22}H590V{PY + 22}H{PX + 200}Z", None),
    ("pan", circle(PX, PY, 200), None),
    ("egg", egg, None),
    ("yolk", circle(PX + 15, PY - 5, 55), None),
    ("steam", None, "M150 175Q125 140 150 110T150 55M240 175Q215 140 240 110T240 55M330 175Q305 140 330 110T330 55"),
]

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

with open(os.path.join(OUT, "friedegg.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
