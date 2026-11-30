"""Writes the Draw group's night scene: a night sky with a big moon and five stars over two rolling hills,
with lots of room to draw. Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/night.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 800, 600


def d(points, close=True):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + ("Z" if close else "")


def circle(cx, cy, r, n=48):
    return [(cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def star(cx, cy, r, n=5, inner=0.45):
    points = []
    for i in range(n * 2):
        radius = r if i % 2 == 0 else r * inner
        a = -math.pi / 2 + math.pi * i / n
        points.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return points


def wave(y0, amp, periods, phase=0, n=80):
    return [(W * i / n, y0 + amp * math.sin(2 * math.pi * periods * i / n + phase)) for i in range(n + 1)]


full = [(0, 0), (W, 0), (W, H), (0, H)]
back = wave(400, 40, 0.8, 0.5)
front = wave(490, 25, 1.1, 2.0)
regions = [("sky", full), ("moon", circle(580, 150, 80)), ("hill", back + [(W, H), (0, H)]), ("field", front + [(W, H), (0, H)])]
lines = [(circle(580, 150, 80), True), (back, False), (front, False)]
for index, (x, y, r) in enumerate([(120, 110, 36), (300, 70, 28), (260, 220, 22), (430, 170, 32), (700, 300, 26)]):
    shape = star(x, y, r)
    regions.append((f"star{index + 1}", shape))
    lines.append((shape, True))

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

with open(os.path.join(OUT, "night.svg"), "w") as f:
    f.write("\n".join(body) + "\n")
