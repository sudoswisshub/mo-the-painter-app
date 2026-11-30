"""Writes the Alien page: a friendly alien with a big round head, two large eyes, a smile, two antennae with balls,
a small body and three stars. The eyes sit inside the head; the smile and antennae are lines.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/alien.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def ellipse(cx, cy, rx, ry, degrees=0, n=40):
    a = math.radians(degrees)
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        x, y = rx * math.cos(t), ry * math.sin(t)
        pts.append((cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + "Z"


def star(cx, cy, r):
    pts = []
    for i in range(10):
        radius = r if i % 2 == 0 else r * 0.45
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + "Z"


def rounded(x, y, w, h, r):
    return (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}"
            f"H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("body", rounded(235, 500, 130, 130, 34), None),
    ("head", ellipse(300, 330, 160, 175), None),
    ("eye1", ellipse(235, 320, 44, 66, 20), None),
    ("eye2", ellipse(365, 320, 44, 66, -20), None),
    ("ball1", circle(190, 80, 24), None),
    ("ball2", circle(410, 80, 24), None),
    ("smile", None, "M245 430Q300 470 355 430"),
    ("antennae", None, "M240 170Q215 130 195 104M360 170Q385 130 405 104"),
    ("star1", star(90, 260, 36), None),
    ("star2", star(510, 220, 40), None),
    ("star3", star(500, 560, 32), None),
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

with open(os.path.join(OUT, "alien.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
