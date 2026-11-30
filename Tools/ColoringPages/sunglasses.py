"""Writes the Sunglasses page: a pair of round sunglasses with a frame and a lens on each side, a bridge, two arms,
a sparkle on each lens and a few stars around them. The lenses and sparkles sit inside the frames.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/sunglasses.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def star(cx, cy, r, points=5, inner=0.45):
    pts = []
    for i in range(points * 2):
        radius = r if i % 2 == 0 else r * inner
        a = -math.pi / 2 + i * math.pi / points
        pts.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + "Z"


LEFT, RIGHT, Y = (185, 340), (415, 340), 340
regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("frame1", circle(185, Y, 98), None),
    ("lens1", circle(185, Y, 74), None),
    ("shine1", star(160, 315, 20, 4, 0.28), None),
    ("frame2", circle(415, Y, 98), None),
    ("lens2", circle(415, Y, 74), None),
    ("shine2", star(390, 315, 20, 4, 0.28), None),
    ("bridge", f"M283 {Y - 14}H317V{Y + 14}H283Z", None),
    ("arms", None, f"M87 {Y - 10}L40 {Y - 30}M513 {Y - 10}L560 {Y - 30}"),
    ("star1", star(120, 160, 36), None),
    ("star2", star(300, 120, 28), None),
    ("star3", star(480, 170, 34), None),
    ("star4", star(130, 560, 30), None),
    ("star5", star(470, 570, 38), None),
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

with open(os.path.join(OUT, "sunglasses.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
