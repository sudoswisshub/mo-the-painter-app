"""Writes the Sled page: a wooden sled with a curled front, a seat made of three planks, two runners and a rope, on a
snowy hill with falling snowballs. The rope is a line; the planks and runners meet edge to edge.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/sled.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def rect(x0, y0, x1, y1):
    return f"M{x0} {y0}H{x1}V{y1}H{x0}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("hill", "M0 560C150 520 300 520 600 570V700H0Z", "M0 560C150 520 300 520 600 570"),
    ("plank1", rect(160, 380, 460, 415), None),
    ("plank2", rect(160, 415, 460, 450), None),
    ("plank3", rect(160, 450, 460, 485), None),
    ("runner1", "M100 505C100 470 150 465 150 505H470V535H150C115 535 100 525 100 505Z", None),
    ("rope", None, "M110 495C60 440 90 330 160 300"),
]
for index, (x, y, r) in enumerate([(110, 120, 24), (300, 90, 18), (480, 150, 28), (200, 230, 16), (440, 260, 20)]):
    regions.append((f"snow{index + 1}", circle(x, y, r), None))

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

with open(os.path.join(OUT, "sled.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
