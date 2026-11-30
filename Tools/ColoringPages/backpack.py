"""Writes the Backpack page: a school backpack with a loop on top, a flap with a buckle, a big front pocket with a
zip, and a star on the pocket. The star sits inside the pocket; the flap, body and pocket meet or nest cleanly.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/backpack.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def rounded(x, y, w, h, r):
    return (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}"
            f"H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")


def star(cx, cy, r):
    pts = []
    for i in range(10):
        radius = r if i % 2 == 0 else r * 0.45
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + "Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", False),
    ("loop", circle(300, 140, 44) + circle(300, 140, 24), True),
    ("flap", "M140 330V250C140 190 200 180 300 180C400 180 460 190 460 250V330Z", False),
    ("body", "M140 330H460V560A50 50 0 0 1 410 610H190A50 50 0 0 1 140 560Z", False),
    ("pocket", rounded(185, 440, 230, 135, 30), False),
    ("star", star(300, 510, 42), False),
    ("buckle", rounded(270, 310, 60, 40, 8), False),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, evenodd in regions:
    rule = ' fill-rule="evenodd"' if evenodd else ""
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none"{rule} d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path, _ in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "backpack.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
