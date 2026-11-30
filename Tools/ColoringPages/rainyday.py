"""Writes the Rainy Day page: a big cloud, falling raindrops, an umbrella and a puddle.
Nothing overlaps, so every outline is drawn whole (the umbrella's handle is a line).

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/rainyday.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def drop(x, y):
    return (f"M{x} {y - 28}C{x + 6} {y - 14} {x + 16} {y - 6} {x + 16} {y + 6}A16 16 0 0 1 {x - 16} {y + 6}"
            f"C{x - 16} {y - 6} {x - 6} {y - 14} {x} {y - 28}Z")


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("cloud", "M120 240A60 60 0 0 1 150 130A80 80 0 0 1 300 90A90 90 0 0 1 450 140A60 60 0 0 1 490 240Z", None),
    ("umbrella", "M130 470A170 170 0 0 1 470 470A56.7 40 0 0 1 356.7 470A56.7 40 0 0 1 243.3 470A56.7 40 0 0 1 130 470Z", None),
    ("handle", None, "M300 470V590A28 28 0 0 1 244 590"),
    ("puddle", "M150 655A150 28 0 1 1 450 655A150 28 0 1 1 150 655Z", None),
]
for index, (x, y) in enumerate([(70, 300), (115, 395), (55, 450), (530, 300), (485, 395), (545, 450)]):
    regions.append((f"drop{index + 1}", drop(x, y), None))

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

with open(os.path.join(OUT, "rainyday.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
