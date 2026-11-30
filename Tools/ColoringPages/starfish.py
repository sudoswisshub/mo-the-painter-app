"""Writes the Starfish page: a big starfish with five dots, a fan-shaped seashell, bubbles and a wavy line of water.
The dots sit inside the starfish; nothing else overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/starfish.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY = 300, 330


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def star(cx, cy, outer, inner):
    points = []
    for i in range(10):
        radius = outer if i % 2 == 0 else inner
        a = -math.pi / 2 + i * math.pi / 5
        points.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def wedge(cx, cy, r, start, end):
    a0, a1 = math.radians(start), math.radians(end)
    p0 = (cx + r * math.cos(a0), cy + r * math.sin(a0))
    p1 = (cx + r * math.cos(a1), cy + r * math.sin(a1))
    return f"M{cx} {cy}L{p0[0]:.1f} {p0[1]:.1f}A{r} {r} 0 0 1 {p1[0]:.1f} {p1[1]:.1f}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("starfish", star(CX, CY, 200, 88), None),
]
for index in range(5):
    a = math.radians(-90 + 72 * index)
    regions.append((f"dot{index + 1}", circle(CX + 118 * math.cos(a), CY + 118 * math.sin(a), 13), None))
for index in range(5):
    regions.append((f"shell{index + 1}", wedge(300, 650, 95, 180 + 36 * index, 216 + 36 * index), None))
for index, (x, y, r) in enumerate([(90, 220, 18), (520, 210, 24), (545, 320, 14)]):
    regions.append((f"bubble{index + 1}", circle(x, y, r), None))
regions.append(("water", None, "M0 100Q75 70 150 100T300 100T450 100T600 100"))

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

with open(os.path.join(OUT, "starfish.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
