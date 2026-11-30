"""Writes the Avocado page: half an avocado with a peel, the soft fruit and a round stone, and a whole one beside it
with a leaf. The fruit and stone sit inside the peel; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/avocado.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700

# The outline of a pear shape as cubic curves (x, y), drawn around (300, 350), scaled and moved as needed.
CURVES = [((380, 120), (420, 230), (440, 330)), ((470, 460), (390, 560), (300, 560)),
          ((210, 560), (130, 460), (160, 330)), ((180, 230), (220, 120), (300, 120))]
START = (300, 120)


def pear(cx, cy, scale):
    def p(point):
        return f"{cx + (point[0] - 300) * scale:.1f} {cy + (point[1] - 350) * scale:.1f}"
    d = f"M{p(START)}"
    for c1, c2, end in CURVES:
        d += f"C{p(c1)} {p(c2)} {p(end)}"
    return d + "Z"


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("peel", pear(240, 360, 1.0)),
    ("flesh", pear(240, 370, 0.86)),
    ("stone", circle(240, 450, 66)),
    ("whole", pear(500, 560, 0.34)),
    ("leaf", "M500 484C508 452 545 440 572 452C558 480 528 494 500 484Z"),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "avocado.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
