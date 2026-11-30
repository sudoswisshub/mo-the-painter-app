"""Writes the Trophy Cup page: a winner's cup with two handles, a stem, a base on a stand, a star on the cup and sparkles
around it. The star sits inside the cup; the other parts meet edge to edge.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/trophycup.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def star(cx, cy, r, points=5, inner=0.45):
    pts = []
    for i in range(points * 2):
        radius = r if i % 2 == 0 else r * inner
        a = -math.pi / 2 + i * math.pi / points
        pts.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + "Z"


def rect(x0, y0, x1, y1):
    return f"M{x0} {y0}H{x1}V{y1}H{x0}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("cup", "M190 180H410V290C410 375 360 420 300 420C240 420 190 375 190 290Z"),
    ("handle1", "M190 215C115 215 115 335 200 335V308C150 308 150 245 190 245Z"),
    ("handle2", "M410 215C485 215 485 335 400 335V308C450 308 450 245 410 245Z"),
    ("star", star(300, 290, 52)),
    ("stem", rect(275, 420, 325, 490)),
    ("baseplate", "M225 490H375L390 530H210Z"),
    ("stand", rect(185, 530, 415, 585)),
    ("sparkle1", star(95, 150, 44, 4, 0.28)),
    ("sparkle2", star(505, 130, 38, 4, 0.28)),
    ("sparkle3", star(300, 100, 30, 4, 0.28)),
    ("sparkle4", star(500, 470, 40, 4, 0.28)),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "trophycup.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
