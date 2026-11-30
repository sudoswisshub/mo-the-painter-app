"""Writes the Dragonfly page: a dragonfly with a head, a body and a long tail, four wings, and a few sparkles.
Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/dragonfly.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def wing(cx, cy, rx, ry, degrees, n=40):
    """A tilted oval wing."""
    a = math.radians(degrees)
    points = []
    for i in range(n):
        t = 2 * math.pi * i / n
        x, y = rx * math.cos(t), ry * math.sin(t)
        points.append((cx + x * math.cos(a) - y * math.sin(a), cy + x * math.sin(a) + y * math.cos(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def sparkle(cx, cy, r):
    points = []
    for i in range(8):
        radius = r if i % 2 == 0 else r * 0.3
        a = -math.pi / 2 + i * math.pi / 4
        points.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("head", circle(300, 170, 36), None),
    ("thorax", circle(300, 255, 30), None),
    ("tail", "M285 292H315V545A15 15 0 0 1 285 545Z", None),
    ("wing1", wing(170, 205, 90, 28, -12), None),
    ("wing2", wing(430, 205, 90, 28, 12), None),
    ("wing3", wing(175, 305, 98, 26, 8), None),
    ("wing4", wing(425, 305, 98, 26, -8), None),
    ("sparkle1", sparkle(90, 450, 38), None),
    ("sparkle2", sparkle(510, 470, 44), None),
    ("sparkle3", sparkle(460, 110, 30), None),
    ("eyes", None, "M288 165H291M309 165H312"),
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

with open(os.path.join(OUT, "dragonfly.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
