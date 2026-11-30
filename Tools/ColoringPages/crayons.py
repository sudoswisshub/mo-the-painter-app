"""Writes the Crayon Box page: a box of five crayons of different heights, each with a pointed tip,
and a label with a star on the front of the box. The star sits inside the label; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/crayons.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
BOX_TOP = 400


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def star(cx, cy, r):
    points = []
    for i in range(10):
        radius = r if i % 2 == 0 else r * 0.45
        a = -math.pi / 2 + i * math.pi / 5
        points.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return poly(points)


regions = [("bg", f"M0 0H{W}V{H}H0Z")]
for index, top in enumerate([230, 260, 205, 245, 220]):
    x = 150 + index * 54
    regions.append((f"tip{index + 1}", poly([(x, top), (x + 44, top), (x + 22, top - 55)])))
    regions.append((f"crayon{index + 1}", poly([(x, top), (x + 44, top), (x + 44, BOX_TOP), (x, BOX_TOP)])))
regions.append(("box", poly([(130, BOX_TOP), (440, BOX_TOP), (440, 580), (130, 580)])))
regions.append(("label", poly([(180, 445), (390, 445), (390, 535), (180, 535)])))
regions.append(("star", star(285, 490, 32)))
regions.append(("scribble", None))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    if path:
        lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if path and name != "bg"]
lines.append('<path d="M470 520Q500 480 530 520T590 520"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "crayons.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
