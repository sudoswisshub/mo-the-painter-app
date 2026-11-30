"""Writes the Fireworks page: three fireworks bursting over a skyline of buildings, each burst a round middle with spokes
ending in round sparks. The spokes are lines; the sparks, middles and buildings are regions that don't overlap.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/fireworks.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
GROUND = 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def rect(x0, y0, x1, y1):
    return f"M{x0} {y0}H{x1}V{y1}H{x0}Z"


regions = [("bg", f"M0 0H{W}V{H}H0Z", None)]
spokes = []
for index, (cx, cy, length, spark) in enumerate([(190, 220, 120, 16), (420, 330, 100, 14), (140, 448, 70, 11)]):
    regions.append((f"burst{index + 1}", circle(cx, cy, 22), None))
    for k in range(8):
        a = math.radians(45 * k + 22.5 * (index % 2))
        spokes.append(f"M{cx + 30 * math.cos(a):.1f} {cy + 30 * math.sin(a):.1f}L{cx + (length - spark) * math.cos(a):.1f} {cy + (length - spark) * math.sin(a):.1f}")
        regions.append((f"spark{index + 1}_{k + 1}", circle(cx + length * math.cos(a), cy + length * math.sin(a), spark), None))
regions.append(("spokes", None, "".join(spokes)))
# A skyline along the bottom.
for index, (x0, x1, top) in enumerate([(0, 110, 590), (110, 210, 540), (210, 320, 610), (320, 430, 560), (430, 520, 600), (520, 600, 530)]):
    regions.append((f"building{index + 1}", rect(x0, top, x1, GROUND), None))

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

with open(os.path.join(OUT, "fireworks.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
