"""Writes the Fox Face page: a fox's face with two tall ears, two eyes, a nose and a smile, and a few leaves
around it. The ears meet the head edge to edge; the eyes and nose sit inside the head.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/foxface.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def ellipse(cx, cy, rx, ry):
    return f"M{cx + rx} {cy}A{rx} {ry} 0 1 1 {cx - rx} {cy}A{rx} {ry} 0 1 1 {cx + rx} {cy}Z"


def leaf(x, y, scale, flip=1):
    p = lambda dx, dy: f"{x + dx * scale * flip:.1f} {y + dy * scale:.1f}"
    return f"M{p(0, 0)}C{p(30, -50)} {p(80, -50)} {p(100, -10)}C{p(60, 30)} {p(20, 20)} {p(0, 0)}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("ear1", poly([(150, 300), (140, 150), (255, 266)]), None),
    ("ear2", poly([(450, 300), (460, 150), (345, 266)]), None),
    ("head", poly([(150, 300), (300, 250), (450, 300), (400, 480), (300, 560), (200, 480)]), None),
    ("eye1", ellipse(235, 340, 20, 28), None),
    ("eye2", ellipse(365, 340, 20, 28), None),
    ("nose", circle(300, 540, 18), None),
    ("smile", None, "M250 480Q300 515 350 480"),
    ("leaf1", leaf(60, 640, 1.0), None),
    ("leaf2", leaf(540, 650, 1.0, -1), None),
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

with open(os.path.join(OUT, "foxface.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
