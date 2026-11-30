"""Writes the Sunflower page: twelve petals around a round middle, on a stem with two leaves, under a sun.
Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/sunflower.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY = 300, 260


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def petal(degrees):
    a = math.radians(degrees)
    ux, uy = math.cos(a), math.sin(a)
    px, py = -uy, ux

    def at(distance, side):
        return (CX + ux * distance + px * side, CY + uy * distance + py * side)

    points = [at(69, -19), at(125, -25), at(172, 0), at(125, 25), at(69, 19)]
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("sun", circle(75, 80, 40)),
    ("ground", f"M0 620H{W}V{H}H0Z"),
    ("stem", "M285 424H315V620H285Z"),
    ("leaf1", "M285 540C230 520 190 540 170 580C230 600 270 585 285 560Z"),
    ("leaf2", "M315 520C370 500 410 520 430 560C370 580 330 565 315 540Z"),
]
for index in range(12):
    regions.append((f"petal{index + 1}", petal(index * 30 + 15)))
regions.append(("middle", circle(CX, CY, 68)))
outlines = {"ground": f"M0 620H{W}"}

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, path in regions:
    if name != "bg":
        lines.append(f'<path d="{outlines.get(name, path)}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "sunflower.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
