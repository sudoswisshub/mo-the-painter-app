"""Writes the Flag page: a waving flag on a pole with a big star and a dot on each side, a pole top and ground.
The star and dots sit inside the flag; the pole is a region of its own.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/flag.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
GROUND = 640


def star(cx, cy, r):
    points = []
    for i in range(10):
        radius = r if i % 2 == 0 else r * 0.45
        a = -math.pi / 2 + i * math.pi / 5
        points.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("ground", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("pole", f"M92 100H116V{GROUND}H92Z", None),
    ("knob", circle(104, 82, 20), None),
    # The flag waves a little: a wavy top and bottom edge.
    ("flag", "M116 120C200 90 260 150 340 120C420 90 480 150 560 120V420C480 450 420 390 340 420C260 450 200 390 116 420Z", None),
    ("star", star(338, 255, 78), None),
    ("dot1", circle(210, 255, 22), None),
    ("dot2", circle(466, 255, 22), None),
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

with open(os.path.join(OUT, "flag.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
