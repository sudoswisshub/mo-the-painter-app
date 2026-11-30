"""Writes the Taxi page: a taxi with a roof sign, two windows, a headlight and two wheels on the road.
The sign, windows and headlight sit inside other shapes, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/taxi.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
ROAD = 460


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(100, 110, 48), None),
    ("road", f"M0 {ROAD}H{W}V{H}H0Z", f"M0 {ROAD}H{W}"),
    ("sign", "M285 150H365V185H285Z", None),
    ("cabin", "M195 270L250 185H400L455 270Z", None),
    ("window1", "M225 262L262 205H300V262Z", None),
    ("window2", "M320 205H388L422 262H320Z", None),
    ("body", "M110 270H490A20 20 0 0 1 510 290V380H90V290A20 20 0 0 1 110 270Z", None),
    ("light", circle(480, 315, 15), None),
    ("wheel1", circle(190, 420, 40), None),
    ("hub1", circle(190, 420, 12), None),
    ("wheel2", circle(410, 420, 40), None),
    ("hub2", circle(410, 420, 12), None),
    ("stripe", None, "M90 335H510"),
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

with open(os.path.join(OUT, "taxi.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
