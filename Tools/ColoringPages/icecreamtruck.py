"""Writes the Ice Cream Truck page: a truck with a serving window, a striped awning, a cab, two wheels and a big
ice cream cone on the roof, on the road under a sun. The window and awning sit inside the body.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/icecreamtruck.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
ROAD = 540


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(500, 110, 50), None),
    ("road", f"M0 {ROAD}H{W}V{H}H0Z", f"M0 {ROAD}H{W}"),
    ("scoop", circle(250, 165, 38), None),
    ("cone", poly([(215, 203), (285, 203), (250, 270)]), None),
    ("body", poly([(100, 270), (410, 270), (410, 470), (100, 470)]), None),
    ("cab", poly([(410, 340), (480, 340), (530, 400), (530, 470), (410, 470)]), None),
    ("cabwindow", poly([(425, 355), (470, 355), (505, 400), (425, 400)]), None),
    ("window", poly([(150, 330), (350, 330), (350, 410), (150, 410)]), None),
    ("awning", poly([(135, 295), (365, 295), (365, 330), (135, 330)]), None),
    ("wheel1", circle(190, 505, 36), None),
    ("hub1", circle(190, 505, 12), None),
    ("wheel2", circle(450, 505, 36), None),
    ("hub2", circle(450, 505, 12), None),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, _ in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, path, outline in regions:
    if name != "bg":
        lines.append(f'<path d="{outline or path}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "icecreamtruck.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
