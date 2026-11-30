"""Writes the Pie page: a round pie seen from above, with a crust ring, six slices and a cherry on each slice.
The cherries sit inside the slices; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/pie.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY = 300, 350
OUTER, INNER = 240, 196


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def wedge(start, end):
    a0, a1 = math.radians(start), math.radians(end)
    p0 = (CX + INNER * math.cos(a0), CY + INNER * math.sin(a0))
    p1 = (CX + INNER * math.cos(a1), CY + INNER * math.sin(a1))
    return f"M{CX} {CY}L{p0[0]:.1f} {p0[1]:.1f}A{INNER} {INNER} 0 0 1 {p1[0]:.1f} {p1[1]:.1f}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", False),
    ("crust", circle(CX, CY, OUTER) + circle(CX, CY, INNER), True),
]
for index in range(6):
    start = -90 + 60 * index
    regions.append((f"slice{index + 1}", wedge(start, start + 60), False))
for index in range(6):
    a = math.radians(-60 + 60 * index)
    regions.append((f"cherry{index + 1}", circle(CX + 118 * math.cos(a), CY + 118 * math.sin(a), 22), False))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, evenodd in regions:
    rule = ' fill-rule="evenodd"' if evenodd else ""
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none"{rule} d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path, _ in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "pie.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
