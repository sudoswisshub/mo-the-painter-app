"""Writes the Bat page: a friendly bat with two ears, big scalloped wings, two eyes and a little smile, flying in front of
a round moon with a few stars. The eyes sit inside the body; the smile is a line.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/bat.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX = 300


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def star(cx, cy, r):
    pts = []
    for i in range(10):
        radius = r if i % 2 == 0 else r * 0.45
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return poly(pts)


def mirror(points):
    return [(2 * CX - x, y) for x, y in points]


left_wing = [(254, 318), (130, 230), (90, 300), (140, 322), (100, 395), (175, 378), (195, 440), (254, 405)]
left_ear = [(252, 298), (250, 205), (292, 262)]
regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("moon", circle(480, 140, 66), None),
    ("wing1", poly(left_wing), None),
    ("wing2", poly(mirror(left_wing)), None),
    ("ear1", poly(left_ear), None),
    ("ear2", poly(mirror(left_ear)), None),
    ("body", f"M{CX - 55} 350A55 90 0 1 1 {CX + 55} 350A55 90 0 1 1 {CX - 55} 350Z", None),
    ("eye1", circle(280, 320, 10), None),
    ("eye2", circle(320, 320, 10), None),
    ("smile", None, "M280 365Q300 385 320 365"),
    ("star1", star(110, 130, 34), None),
    ("star2", star(300, 100, 26), None),
    ("star3", star(500, 520, 32), None),
    ("star4", star(120, 560, 28), None),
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

with open(os.path.join(OUT, "bat.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
