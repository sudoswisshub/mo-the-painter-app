"""Writes the Compass page: a round compass with a ring, a face, an eight-point star and a loop on top.
The points and the middle dot sit inside the face; the loop is a ring of its own.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/compass.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY = 300, 380


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def point(degrees, length, width, base):
    """A narrow triangle pointing out from the middle (0 degrees is up)."""
    a = math.radians(degrees - 90)
    ux, uy = math.cos(a), math.sin(a)
    px, py = -uy, ux
    return poly([(CX + ux * base + px * width, CY + uy * base + py * width), (CX + ux * length, CY + uy * length),
                 (CX + ux * base - px * width, CY + uy * base - py * width)])


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", False),
    ("loop", circle(CX, 118, 36) + circle(CX, 118, 18), True),
    ("ring", circle(CX, CY, 230) + circle(CX, CY, 192), True),
    ("face", circle(CX, CY, 192), False),
]
regions.append(("middle", circle(CX, CY, 14), False))
# Eight points: four long ones (north, east, south, west) and four short ones between them.
for index, degrees in enumerate([0, 90, 180, 270]):
    regions.append((f"point{index + 1}", point(degrees, 170, 13, 32), False))
for index, degrees in enumerate([45, 135, 225, 315]):
    regions.append((f"short{index + 1}", point(degrees, 105, 9, 38), False))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, evenodd in regions:
    rule = ' fill-rule="evenodd"' if evenodd else ""
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none"{rule} d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path, _ in regions if name not in ("bg", "face")]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "compass.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
