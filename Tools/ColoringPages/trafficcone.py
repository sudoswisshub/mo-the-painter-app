"""Writes the Traffic Cone page: a cone in three bands on a square base, with ground and a sun.
Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/trafficcone.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
GROUND = 600


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def edge(y):
    """Left and right x of the cone's sides at height y."""
    t = (y - 170) / 390
    return 280 - 80 * t, 320 + 80 * t


def band(y0, y1):
    (l0, r0), (l1, r1) = edge(y0), edge(y1)
    return poly([(l0, y0), (r0, y0), (r1, y1), (l1, y1)])


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(480, 120, 52), None),
    ("ground", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("base", f"M150 560H450V{GROUND}H150Z", None),
    ("band1", band(170, 300), None),
    ("band2", band(300, 430), None),
    ("band3", band(430, 560), None),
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

with open(os.path.join(OUT, "trafficcone.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
