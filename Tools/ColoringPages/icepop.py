"""Writes the Ice Pop page: a pop in three bands on a stick, with three sparkles.
Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/icepop.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def sparkle(cx, cy, r):
    points = []
    for i in range(8):
        radius = r if i % 2 == 0 else r * 0.3
        a = -math.pi / 2 + i * math.pi / 4
        points.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("top", "M200 250V220A100 100 0 0 1 400 220V250Z"),
    ("middle", "M200 250H400V380H200Z"),
    ("bottom", "M200 380H400V460A40 40 0 0 1 360 500H240A40 40 0 0 1 200 460Z"),
    ("stick", "M275 500H325V620A25 25 0 0 1 275 620Z"),
    ("sparkle1", sparkle(110, 170, 45)),
    ("sparkle2", sparkle(505, 300, 55)),
    ("sparkle3", sparkle(125, 480, 40)),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "icepop.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
