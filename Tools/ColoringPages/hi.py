"""Writes the Hi! page: the word HI in big block letters, each bar its own piece to color, with a heart and stars.
The bars meet edge to edge, so nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/hi.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def rect(x0, y0, x1, y1):
    return f"M{x0} {y0}H{x1}V{y1}H{x0}Z"


def star(cx, cy, r):
    pts = []
    for i in range(10):
        radius = r if i % 2 == 0 else r * 0.45
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + "Z"


def heart(cx, cy, s):
    p = lambda x, y: f"{cx + x * s:.1f} {cy + y * s:.1f}"
    return (f"M{p(0, 0.9)}C{p(-0.35, 0.62)} {p(-1, 0.18)} {p(-1, -0.3)}C{p(-1, -0.72)} {p(-0.68, -0.95)} {p(-0.38, -0.95)}"
            f"C{p(-0.18, -0.95)} {p(-0.05, -0.84)} {p(0, -0.7)}C{p(0.05, -0.84)} {p(0.18, -0.95)} {p(0.38, -0.95)}"
            f"C{p(0.68, -0.95)} {p(1, -0.72)} {p(1, -0.3)}C{p(1, 0.18)} {p(0.35, 0.62)} {p(0, 0.9)}Z")


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    # The H: two tall bars and a bar across the middle.
    ("h_left", rect(50, 190, 110, 490)),
    ("h_cross", rect(110, 310, 230, 370)),
    ("h_right", rect(230, 190, 290, 490)),
    # The I: a bar on top, one below and a stem between them.
    ("i_top", rect(350, 190, 540, 250)),
    ("i_stem", rect(415, 250, 475, 430)),
    ("i_bottom", rect(350, 430, 540, 490)),
    ("heart", heart(300, 600, 55)),
    ("star1", star(100, 90, 36)),
    ("star2", star(300, 70, 28)),
    ("star3", star(500, 100, 38)),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "hi.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
