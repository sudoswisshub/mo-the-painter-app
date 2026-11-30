"""Writes the Cheese page: a big wedge of cheese with three holes, a top face and a little mouse sitting on top,
on the table. The holes sit inside the wedge; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/cheese.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
TABLE = 560


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("table", f"M0 {TABLE}H{W}V{H}H0Z", f"M0 {TABLE}H{W}"),
    # The top of the wedge, seen from above and to the side, and its front.
    ("top", poly([(90, 400), (330, 300), (510, 400), (270, 450)]), None),
    ("front", poly([(90, 400), (90, TABLE), (270, TABLE), (270, 450)]), None),
    ("side", poly([(270, 450), (270, TABLE), (510, TABLE), (510, 400)]), None),
    ("hole1", circle(180, 490, 26), None),
    ("hole2", circle(380, 500, 30), None),
    ("hole3", circle(450, 455, 16), None),
    ("hole4", circle(330, 400, 20), None),
    # A mouse sitting on the peak: a head, two ears and two eyes.
    ("ear1", circle(282, 216, 22), None),
    ("ear2", circle(378, 216, 22), None),
    ("head", circle(330, 258, 42), None),
    ("eye1", circle(316, 250, 6), None),
    ("eye2", circle(344, 250, 6), None),
]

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

with open(os.path.join(OUT, "cheese.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
