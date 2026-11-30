"""Writes the Pencil page: a pencil on its side with an eraser, a metal band, three stripes and a sharp tip,
three sparkles above and a wavy line it has drawn. Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/pencil.py ColorBuddySwift/ColoringPages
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
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("eraser", "M120 300H90A30 30 0 0 0 60 330V370A30 30 0 0 0 90 400H120Z", None),
    ("band", "M120 300H165V400H120Z", None),
    ("stripe1", "M165 300H420V333H165Z", None),
    ("stripe2", "M165 333H420V367H165Z", None),
    ("stripe3", "M165 367H420V400H165Z", None),
    ("wood", "M420 300L495 337.5V362.5L420 400Z", None),
    ("lead", "M495 337.5L525 350L495 362.5Z", None),
    ("sparkle1", sparkle(150, 170, 45), None),
    ("sparkle2", sparkle(300, 120, 55), None),
    ("sparkle3", sparkle(455, 180, 40), None),
    ("line", None, "M70 540Q130 480 190 540T310 540T430 540T550 540"),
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

with open(os.path.join(OUT, "pencil.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
