"""Writes the Soccer Ball page: a ball with a pentagon in the middle, five more around it joined by seams, resting on
the grass with a sun above. The pentagons sit inside the ball; the seams are lines.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/soccerball.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY, R = 300, 360, 200
GROUND = CY + R


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def pentagon(cx, cy, r, rotation):
    pts = [(cx + r * math.cos(math.radians(rotation + 72 * i)), cy + r * math.sin(math.radians(rotation + 72 * i))) for i in range(5)]
    return pts


def path(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


middle = pentagon(CX, CY, 58, -90)
regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(500, 100, 46), None),
    ("grass", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("ball", circle(CX, CY, R), None),
    ("center", path(middle), None),
]
seams = []
for index in range(5):
    angle = -90 + 72 * index + 36
    px, py = CX + 150 * math.cos(math.radians(angle)), CY + 150 * math.sin(math.radians(angle))
    patch = pentagon(px, py, 40, angle + 180)
    regions.append((f"patch{index + 1}", path(patch), None))
    # A seam from each middle corner to the nearest corner of the patch beyond it.
    corner = middle[(index + 1) % 5]
    nearest = min(patch, key=lambda p: (p[0] - corner[0]) ** 2 + (p[1] - corner[1]) ** 2)
    seams.append(f"M{corner[0]:.1f} {corner[1]:.1f}L{nearest[0]:.1f} {nearest[1]:.1f}")
regions.append(("seams", None, "".join(seams)))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, p, _ in regions:
    if p:
        lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{p}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, p, outline in regions:
    if name != "bg":
        lines.append(f'<path d="{outline or p}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "soccerball.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
