"""Writes the Flower Wreath page: a ring of ten round flowers, each with a round middle, around an empty space in the
middle, with a bow at the bottom. The middles sit inside the flowers; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/wreath.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY, RING = 300, 330, 175
COUNT = 10


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


regions = [("bg", f"M0 0H{W}V{H}H0Z")]
for index in range(COUNT):
    a = math.radians(-90 + 360 * index / COUNT)
    x, y = CX + RING * math.cos(a), CY + RING * math.sin(a)
    regions.append((f"flower{index + 1}", circle(x, y, 48)))
    regions.append((f"middle{index + 1}", circle(x, y, 17)))
# A bow where the ends of the wreath meet at the bottom: two loops and a knot.
by = CY + RING + 96
regions.append(("bowleft", poly([(300, by), (230, by - 40), (225, by + 40)])))
regions.append(("bowright", poly([(300, by), (370, by - 40), (375, by + 40)])))
regions.append(("knot", circle(300, by, 16)))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "wreath.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
