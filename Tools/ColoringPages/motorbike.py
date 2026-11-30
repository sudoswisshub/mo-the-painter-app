"""Writes the Motorbike page: a motorbike with two wheels and hubs, a tank and seat, a headlight, a road and a sun.
The hubs sit inside the wheels; the forks and handlebar are lines.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/motorbike.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
ROAD = 520


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(480, 120, 50), None),
    ("road", f"M0 {ROAD}H{W}V{H}H0Z", f"M0 {ROAD}H{W}"),
    ("wheel1", circle(150, 455, 62), None),
    ("hub1", circle(150, 455, 16), None),
    ("wheel2", circle(450, 455, 62), None),
    ("hub2", circle(450, 455, 16), None),
    ("seat", poly([(170, 335), (270, 335), (290, 360), (170, 360)]), None),
    ("tank", poly([(290, 305), (390, 320), (400, 375), (300, 385), (290, 360)]), None),
    ("engine", poly([(215, 375), (285, 375), (285, 425), (215, 425)]), None),
    ("light", circle(445, 335, 20), None),
    ("forks", None, "M450 455L415 330M150 455L215 375"),
    ("handlebar", None, "M395 305H435"),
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

with open(os.path.join(OUT, "motorbike.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
