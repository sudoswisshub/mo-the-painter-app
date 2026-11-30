"""Writes the Ice Cream Sundae page: a glass dish on a stem with three scoops piled up, a cherry on top, a wafer and
sprinkles. The scoops just touch each other and the dish; nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/sundae.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("cherry", circle(300, 158, 22)),
    ("scoop1", circle(300, 238, 56)),
    ("scoop2", circle(238, 330, 56)),
    ("scoop3", circle(362, 330, 56)),
    ("dish", poly([(160, 386), (440, 386), (385, 520), (215, 520)])),
    ("stem", poly([(283, 520), (317, 520), (317, 590), (283, 590)])),
    ("base", poly([(225, 590), (375, 590), (375, 620), (225, 620)])),
    ("wafer", poly([(402, 386), (432, 386), (482, 270), (452, 256)])),
    ("sprinkle1", circle(110, 250, 14)),
    ("sprinkle2", circle(500, 520, 18)),
    ("sprinkle3", circle(100, 480, 20)),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "sundae.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
