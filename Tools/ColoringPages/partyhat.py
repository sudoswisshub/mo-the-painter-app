"""Writes the Party Hat page: a cone-shaped party hat in four bands with a pompom on top, and confetti falling around it.
The bands meet edge to edge; nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/partyhat.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
TOP, BOTTOM = 200, 580
HALF_BASE = 130


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def half_width(y):
    return HALF_BASE * (y - TOP) / (BOTTOM - TOP)


def band(y0, y1):
    return poly([(300 - half_width(y0), y0), (300 + half_width(y0), y0), (300 + half_width(y1), y1), (300 - half_width(y1), y1)])


cuts = [TOP, 300, 400, 490, BOTTOM]
regions = [("bg", f"M0 0H{W}V{H}H0Z"), ("pompom", circle(300, TOP - 32, 32))]
tip = poly([(300, TOP), (300 + half_width(cuts[1]), cuts[1]), (300 - half_width(cuts[1]), cuts[1])])
regions.append(("band1", tip))
for index in range(1, 4):
    regions.append((f"band{index + 1}", band(cuts[index], cuts[index + 1])))
for index, (x, y, r) in enumerate([(100, 150, 20), (480, 130, 26), (130, 330, 16), (490, 380, 22), (90, 560, 24), (510, 600, 18)]):
    regions.append((f"confetti{index + 1}", circle(x, y, r)))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "partyhat.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
