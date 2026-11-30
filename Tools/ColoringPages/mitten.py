"""Writes the Mitten page: a mitten with a thumb, a cuff, a star and two dots on the front, and falling snow.
The star and dots sit inside the mitten; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/mitten.py ColorBuddySwift/ColoringPages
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
    ("mitten", "M190 520V300C190 200 260 150 300 150C340 150 410 200 410 300V520Z"),
    ("thumb", "M190 400C140 380 100 400 100 440C100 480 140 490 190 470Z"),
    ("cuff", "M175 520H425V590H175Z"),
    ("star", star(300, 330, 62)),
    ("dot1", circle(250, 450, 18)),
    ("dot2", circle(350, 450, 18)),
]
for index, (x, y, r) in enumerate([(90, 130, 22), (500, 110, 28), (520, 330, 16), (80, 600, 20), (510, 600, 24)]):
    regions.append((f"snow{index + 1}", circle(x, y, r)))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "mitten.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
