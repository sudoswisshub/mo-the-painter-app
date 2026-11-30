"""Writes the Lunchbox page: a lunchbox with a handle, a lid and a body with a star on the front, and a few sparkles.
The star sits inside the body; the lid, body and handle meet edge to edge.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/lunchbox.py ColorBuddySwift/ColoringPages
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


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("handle", "M215 340V290C215 215 385 215 385 290V340H358V292C358 250 242 250 242 292V340Z"),
    ("lid", "M110 340H490V410H110Z"),
    ("body", "M110 410H490V560A36 36 0 0 1 454 596H146A36 36 0 0 1 110 560Z"),
    ("star", star(300, 500, 58)),
    ("latch", "M270 395H330V425H270Z"),
    ("sparkle1", star(100, 200, 44, 4, 0.28)),
    ("sparkle2", star(510, 180, 38, 4, 0.28)),
    ("sparkle3", star(300, 130, 30, 4, 0.28)),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "lunchbox.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
