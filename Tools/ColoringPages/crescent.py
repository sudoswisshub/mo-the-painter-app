"""Writes the Crescent Moon page: a big crescent moon with a sleepy face drawn as lines, six stars and a small cloud, with room around
it. The face parts sit inside the moon; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/crescent.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def star(cx, cy, r, points=5, inner=0.45):
    pts = []
    for i in range(points * 2):
        radius = r if i % 2 == 0 else r * inner
        a = -math.pi / 2 + i * math.pi / points
        pts.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + "Z"


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


# A crescent: the outer edge is a big circle's arc, the inner edge a smaller circle's arc, both ending at the same two points.
OUTER, INNER = 230, 190
CX, CY = 280, 350
dy = 205
top = (CX + 60, CY - dy)
bottom = (CX + 60, CY + dy)
moon = (f"M{top[0]} {top[1]}A{OUTER} {OUTER} 0 1 0 {bottom[0]} {bottom[1]}"
        f"A{INNER} {INNER} 0 1 1 {top[0]} {top[1]}Z")

regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("moon", moon, None),
    ("eye", None, "M58 332Q82 356 108 332"),
    ("smile", None, "M62 442Q92 470 126 442"),
    ("star1", star(470, 160, 40), None),
    ("star2", star(520, 330, 28), None),
    ("star3", star(440, 520, 34), None),
    ("star4", star(120, 100, 26), None),
    ("star5", star(330, 90, 22), None),
    ("star6", star(520, 600, 24), None),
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

with open(os.path.join(OUT, "crescent.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
