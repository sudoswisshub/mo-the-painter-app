"""Writes the Snowflake page: a hexagon in the middle, six long arms each with a diamond at its tip,
and a few falling snowballs. Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/snowflake.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY = 300, 350


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def arm_points(degrees, parts):
    a = math.radians(degrees)
    ux, uy = math.cos(a), math.sin(a)
    px, py = -uy, ux
    return [(CX + ux * d + px * s, CY + uy * d + py * s) for d, s in parts]


regions = [("bg", f"M0 0H{W}V{H}H0Z")]
hexagon = [(CX + 46 * math.cos(math.radians(60 * i)), CY + 46 * math.sin(math.radians(60 * i))) for i in range(6)]
regions.append(("middle", poly(hexagon)))
for i in range(6):
    angle = -90 + 60 * i
    # A long kite from the middle, then a diamond at its tip.
    regions.append((f"arm{i + 1}", poly(arm_points(angle, [(42, 0), (110, -28), (176, 0), (110, 28)]))))
    regions.append((f"tip{i + 1}", poly(arm_points(angle, [(188, 0), (214, -16), (240, 0), (214, 16)]))))
for index, (x, y, r) in enumerate([(70, 90, 22), (520, 110, 28), (60, 600, 26), (530, 590, 20), (300, 650, 16), (95, 350, 14)]):
    regions.append((f"snow{index + 1}", circle(x, y, r)))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "snowflake.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
