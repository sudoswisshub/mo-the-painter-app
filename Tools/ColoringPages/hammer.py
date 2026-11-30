"""Writes the Hammer page: a hammer standing up with a head, a grip in three bands, and a nail going into a board,
with a few sparks. Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/hammer.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def rect(x0, y0, x1, y1):
    return poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])


def spark(cx, cy, r):
    points = []
    for i in range(8):
        radius = r if i % 2 == 0 else r * 0.3
        a = -math.pi / 2 + i * math.pi / 4
        points.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return poly(points)


regions = [
    ("bg", rect(0, 0, W, H)),
    ("head", poly([(160, 150), (440, 150), (460, 175), (440, 230), (160, 230), (140, 190)])),
    ("neck", rect(270, 230, 330, 260)),
    ("grip1", rect(280, 260, 320, 340)),
    ("grip2", rect(280, 340, 320, 420)),
    ("grip3", poly([(280, 420), (320, 420), (320, 500), (300, 520), (280, 500)])),
    ("board", rect(60, 590, 540, 660)),
    ("nailhead", rect(450, 530, 520, 556)),
    ("nail", poly([(475, 556), (495, 556), (495, 590), (485, 590), (475, 590)])),
    ("spark1", spark(110, 300, 40)),
    ("spark2", spark(500, 330, 46)),
    ("spark3", spark(150, 470, 32)),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "hammer.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
