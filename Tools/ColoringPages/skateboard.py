"""Writes the Skateboard page: a board with a star on it, two wheels on trucks, speed lines, ground and a sun.
Only the star and the wheel hubs sit inside other shapes, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/skateboard.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
GROUND = 470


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
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(500, 130, 50), None),
    ("ground", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("deck", "M110 320H490A20 20 0 0 1 490 360H110A20 20 0 0 1 110 320Z", None),
    ("star", star(300, 340, 15), None),
    ("truck1", "M172 360H208V400H172Z", None),
    ("truck2", "M392 360H428V400H392Z", None),
    ("wheel1", circle(190, 438, 32), None),
    ("hub1", circle(190, 438, 10), None),
    ("wheel2", circle(410, 438, 32), None),
    ("hub2", circle(410, 438, 10), None),
    ("speed", None, "M25 325H65M15 340H60M25 355H65"),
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

with open(os.path.join(OUT, "skateboard.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
