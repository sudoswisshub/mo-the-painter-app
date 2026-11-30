"""Writes the Monkey page: a monkey's face with two round ears, a lighter face patch, two eyes, a nose and a smile, and a
banana below. The ears' insides, the patch, eyes and nose sit inside the head; the smile is a line.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/monkey.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def ellipse(cx, cy, rx, ry):
    return f"M{cx + rx} {cy}A{rx} {ry} 0 1 1 {cx - rx} {cy}A{rx} {ry} 0 1 1 {cx + rx} {cy}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("ear1", circle(120, 300, 52), None),
    ("ear2", circle(480, 300, 52), None),
    ("head", circle(300, 300, 130), None),
    ("earinner1", circle(120, 300, 26), None),
    ("earinner2", circle(480, 300, 26), None),
    ("patch", "M300 235C350 205 420 250 400 320C395 380 350 410 300 410C250 410 205 380 200 320C180 250 250 205 300 235Z", None),
    ("eye1", circle(262, 300, 15), None),
    ("eye2", circle(338, 300, 15), None),
    ("nose", ellipse(300, 345, 28, 18), None),
    ("smile", None, "M250 380Q300 420 350 380"),
    ("banana", "M110 560C170 620 300 640 400 590C340 690 190 690 110 560Z", None),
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

with open(os.path.join(OUT, "monkey.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
