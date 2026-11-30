"""Writes the Smoothie page: a tall glass of smoothie with a bent straw and bubbles, and an orange slice beside it.
The bubbles sit inside the drink and the slice's segments are lines; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/smoothie.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
TOP, SURFACE, BOTTOM = 250, 330, 590


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def side(y):
    """Left and right x of the glass at height y: wide at the top, narrower at the bottom."""
    t = (y - TOP) / (BOTTOM - TOP)
    return 190 + 30 * t, 410 - 30 * t


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


(l0, r0), (l1, r1), (l2, r2) = side(TOP), side(SURFACE), side(BOTTOM)
regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("straw", "M335 250L375 110L402 118L362 250Z", None),
    ("glass", poly([(l0, TOP), (r0, TOP), (r1, SURFACE), (l1, SURFACE)]), None),
    ("drink", poly([(l1, SURFACE), (r1, SURFACE), (r2, BOTTOM), (l2, BOTTOM)]), None),
    ("bubble1", circle(270, 400, 20), None),
    ("bubble2", circle(335, 450, 14), None),
    ("bubble3", circle(300, 520, 24), None),
    ("slice", circle(110, 520, 62), None),
    ("pulp", circle(110, 520, 44), None),
    ("segments", None, "M110 476V564M66 520H154M79 489L141 551M141 489L79 551"),
    ("base", poly([(l2 - 10, BOTTOM), (r2 + 10, BOTTOM), (r2 + 10, BOTTOM + 25), (l2 - 10, BOTTOM + 25)]), None),
]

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

with open(os.path.join(OUT, "smoothie.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
