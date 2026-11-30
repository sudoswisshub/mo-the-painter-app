"""Writes the Christmas Stocking page: a stocking with a fluffy cuff, a heel and toe patch, a star on the leg, hanging
from a nail with a loop, with a few snowballs falling around it. The star and patches sit inside the stocking.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/stocking.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def rounded(x, y, w, h, r):
    return (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}"
            f"H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")


def star(cx, cy, r):
    pts = []
    for i in range(10):
        radius = r if i % 2 == 0 else r * 0.45
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return poly(pts)


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", False),
    ("loop", circle(310, 100, 30) + circle(310, 100, 14), True),
    ("cuff", rounded(210, 140, 200, 70, 30), False),
    ("stocking", poly([(225, 210), (395, 210), (395, 420), (500, 480), (505, 570), (420, 600), (320, 590), (225, 470)]), False),
    ("star", star(310, 320, 48), False),
    ("heel", circle(338, 505, 28), False),
    ("toe", circle(440, 540, 38), False),
]
for index, (x, y, r) in enumerate([(100, 220, 24), (520, 200, 30), (110, 450, 18), (80, 600, 26), (540, 360, 20)]):
    regions.append((f"snow{index + 1}", circle(x, y, r), False))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, evenodd in regions:
    rule = ' fill-rule="evenodd"' if evenodd else ""
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none"{rule} d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path, _ in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "stocking.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
