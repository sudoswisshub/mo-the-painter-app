"""Writes the Daisy page: a daisy with eight long petals around a round middle, a stem with two leaves and the ground.
The petals just clear the middle and each other, so nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/daisy.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY = 300, 260
GROUND = 620


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def petal(degrees, distance=146, rx=30, ry=70, n=36):
    """A long oval petal pointing out from the middle at the given angle."""
    a = math.radians(degrees)
    mx, my = CX + distance * math.cos(a), CY + distance * math.sin(a)
    points = []
    for i in range(n):
        t = 2 * math.pi * i / n
        x, y = ry * math.cos(t), rx * math.sin(t)  # long along the petal's direction
        points.append((mx + x * math.cos(a) - y * math.sin(a), my + x * math.sin(a) + y * math.cos(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("ground", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("stem", f"M288 {CY + 216}H312V{GROUND}H288Z", None),
    ("leaf1", f"M288 560C240 515 190 535 180 585C235 610 280 595 288 575Z", None),
    ("leaf2", f"M312 520C360 475 410 495 420 545C365 570 320 555 312 535Z", None),
]
for index in range(8):
    regions.append((f"petal{index + 1}", petal(index * 45, 146), None))
regions.append(("middle", circle(CX, CY, 62), None))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, _ in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, path, outline in regions:
    if name != "bg":
        lines.append(f'<path d="{outline or path}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "daisy.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
