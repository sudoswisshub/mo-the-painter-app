"""Writes the Bow Tie page: two wings with dots, a knot in the middle, a shirt collar behind it and stars above.
The dots sit inside the wings and the wings' points meet the knot's sides; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/bowtie.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def star(cx, cy, r):
    points = []
    for i in range(10):
        radius = r if i % 2 == 0 else r * 0.45
        a = -math.pi / 2 + i * math.pi / 5
        points.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("wing_left", "M257 400L90 300C70 290 70 510 90 500Z"),
    ("wing_right", "M343 400L510 300C530 290 530 510 510 500Z"),
    ("knot", "M265 340H335C345 340 345 460 335 460H265C255 460 255 340 265 340Z"),
    ("dot_l1", circle(180, 400, 22)),
    ("dot_l2", circle(125, 400, 15)),
    ("dot_r1", circle(420, 400, 22)),
    ("dot_r2", circle(475, 400, 15)),
    ("star1", star(110, 130, 40)),
    ("star2", star(300, 100, 32)),
    ("star3", star(490, 140, 44)),
    ("star4", star(150, 600, 30)),
    ("star5", star(450, 590, 36)),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "bowtie.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
