"""Writes the Candy page: a wrapped sweet with a round middle, three dots, two twisted wrapper ends and sparkles.
The dots sit inside the middle; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/candy.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY, R = 300, 350, 100


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def sparkle(cx, cy, r):
    points = []
    for i in range(8):
        radius = r if i % 2 == 0 else r * 0.3
        a = -math.pi / 2 + i * math.pi / 4
        points.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return poly(points)


# Each wrapper end is a bow shape: it touches the middle at a point and fans out to a wavy edge.
left = f"M{CX - R} {CY}L{CX - R - 40} {CY - 70}L{CX - R - 90} {CY - 40}L{CX - R - 70} {CY}L{CX - R - 90} {CY + 40}L{CX - R - 40} {CY + 70}Z"
right = f"M{CX + R} {CY}L{CX + R + 40} {CY - 70}L{CX + R + 90} {CY - 40}L{CX + R + 70} {CY}L{CX + R + 90} {CY + 40}L{CX + R + 40} {CY + 70}Z"

regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("left", left),
    ("right", right),
    ("middle", circle(CX, CY, R)),
    ("dot1", circle(CX - 40, CY - 30, 16)),
    ("dot2", circle(CX + 35, CY - 20, 16)),
    ("dot3", circle(CX - 5, CY + 40, 16)),
    ("sparkle1", sparkle(110, 170, 44)),
    ("sparkle2", sparkle(490, 520, 50)),
    ("sparkle3", sparkle(300, 160, 34)),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "candy.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
