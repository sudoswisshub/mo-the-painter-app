"""Writes the Pineapple page: an oval fruit with a pattern of little diamonds on it, and a crown of five leaves.
The diamonds sit inside the fruit; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/pineapple.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY, RX, RY = 300, 440, 120, 165


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def diamond(cx, cy, hw=36, hh=26):
    return poly([(cx, cy - hh), (cx + hw, cy), (cx, cy + hh), (cx - hw, cy)])


body = f"M{CX - RX} {CY}A{RX} {RY} 0 1 1 {CX + RX} {CY}A{RX} {RY} 0 1 1 {CX - RX} {CY}Z"
regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("body", body),
]
rows = [(336, [264, 336]), (388, [228, 300, 372]), (440, [264, 336]), (492, [228, 300, 372]), (544, [264, 336])]
count = 0
for y, xs in rows:
    for x in xs:
        count += 1
        regions.append((f"diamond{count}", diamond(x, y)))
# The crown: a tall middle leaf with two shorter leaves on each side, each leaf its own piece.
leaves = [
    [(300, 270), (270, 120), (300, 60), (330, 120)],
    [(262, 285), (200, 150), (190, 95), (245, 140), (280, 255)],
    [(338, 285), (400, 150), (410, 95), (355, 140), (320, 255)],
    [(235, 305), (150, 215), (125, 165), (200, 205), (250, 280)],
    [(365, 305), (450, 215), (475, 165), (400, 205), (350, 280)],
]
for index, points in enumerate(leaves):
    regions.append((f"leaf{index + 1}", poly(points)))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "pineapple.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
