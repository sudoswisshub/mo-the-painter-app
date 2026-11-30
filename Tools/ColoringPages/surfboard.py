"""Writes the Surfboard page: a surfboard standing up in two halves along its middle, a wavy sea at the
bottom, a sun and a few seagulls. The seagulls are lines; nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/surfboard.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(480, 120, 55), None),
    ("boardleft", "M300 90C205 200 205 470 300 590Z", None),
    ("boardright", "M300 90C395 200 395 470 300 590Z", None),
    ("sea", f"M0 600Q75 570 150 600T300 600T450 600T600 600V{H}H0Z", f"M0 600Q75 570 150 600T300 600T450 600T600 600"),
    ("birds", None, "M90 190Q110 165 130 190Q150 165 170 190M120 280Q135 262 150 280Q165 262 180 280"),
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

with open(os.path.join(OUT, "surfboard.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
