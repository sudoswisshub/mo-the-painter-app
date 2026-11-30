"""Writes the Draw group's garden scene: a lawn with three big flowers and a butterfly under a sun and a cloud,
with lots of room to draw. Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/garden.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 800, 600


def d(points, close=True):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + ("Z" if close else "")


def circle(cx, cy, r, n=48):
    return [(cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def ellipse(cx, cy, rx, ry, n=48):
    return [(cx + rx * math.cos(2 * math.pi * i / n), cy + ry * math.sin(2 * math.pi * i / n)) for i in range(n)]


def wave(y0, amp, periods, phase=0, n=80):
    return [(W * i / n, y0 + amp * math.sin(2 * math.pi * periods * i / n + phase)) for i in range(n + 1)]


def cloud(cx, cy, w):
    bumps = [(cx - w * 0.26, w * 0.2), (cx, w * 0.27), (cx + w * 0.26, w * 0.2)]
    base = cy + w * 0.08
    left, right = cx - w * 0.46, cx + w * 0.46
    points = [(left, base)]
    for i in range(61):
        x = left + (right - left) * i / 60
        tops = [base - (r * r - (x - bx) ** 2) ** 0.5 * 0.85 for bx, r in bumps if abs(x - bx) <= r]
        points.append((x, min(tops) if tops else base))
    points.append((right, base))
    return points


full = [(0, 0), (W, 0), (W, H), (0, H)]
lawn_line = wave(410, 18, 1.2, 0.6)
regions = [("sky", full), ("sun", circle(100, 95, 52)), ("lawn", lawn_line + [(W, H), (0, H)])]
lines = [(circle(100, 95, 52), True), (lawn_line, False)]

clouds = cloud(520, 110, 190)
regions.append(("cloud", clouds))
lines.append((clouds, True))

# Three flowers: a round middle, six petals just touching it and each other, and a curved stem.
for index, (x, y) in enumerate([(150, 300), (410, 270), (650, 320)]):
    regions.append((f"middle{index + 1}", circle(x, y, 22)))
    lines.append((circle(x, y, 22), True))
    for petal in range(6):
        a = -math.pi / 2 + petal * math.pi / 3
        shape = circle(x + 44 * math.cos(a), y + 44 * math.sin(a), 22)
        regions.append((f"petal{index + 1}_{petal + 1}", shape))
        lines.append((shape, True))
    stem = [(x, y + 66), (x + 6, y + 120), (x - 4, y + 190), (x + 2, y + 260)]
    lines.append((stem, False))

# A butterfly: two wings on each side of a body line, with two feelers.
for name, (cx, cy) in [("wing1", (255, 180)), ("wing2", (345, 180))]:
    shape = ellipse(cx, cy, 36, 28)
    regions.append((name, shape))
    lines.append((shape, True))
lines.append(([(300, 158), (300, 205)], False))
lines.append(([(300, 158), (288, 138)], False))
lines.append(([(300, 158), (312, 138)], False))

body = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
        f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, points in regions:
    body.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{d(points)}"/>')
body.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for points, close in lines:
    body.append(f'<path d="{d(points, close)}"/>')
body.append('</g>')
body.append(f'<rect x="3" y="3" width="{W - 6}" height="{H - 6}" rx="18" fill="none" stroke="#c9c9d6" stroke-width="6"/>')
body.append('</svg>')

with open(os.path.join(OUT, "garden.svg"), "w") as f:
    f.write("\n".join(body) + "\n")
