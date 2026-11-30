"""Writes the Gnome page: a garden gnome with a tall pointed hat, a round face and nose, a long beard, a rounded body
with two buttons, and boots, standing on the grass. The nose and buttons sit inside the face and body.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/gnome.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
GROUND = 640


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def rounded(x, y, w, h, r):
    return (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}"
            f"H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("grass", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("hat", "M300 70C310 130 350 190 395 245H205C250 190 290 130 300 70Z", None),
    ("brim", rounded(185, 245, 230, 28, 14), None),
    ("face", circle(300, 330, 57), None),
    ("nose", circle(300, 335, 20), None),
    ("beard", poly([(250, 388), (350, 388), (300, 488)]), None),
    ("body", rounded(235, 488, 130, 102, 30), None),
    ("button1", circle(300, 524, 11), None),
    ("button2", circle(300, 558, 11), None),
    ("boot1", rounded(235, 590, 62, 50, 14), None),
    ("boot2", rounded(303, 590, 62, 50, 14), None),
    ("flower1", circle(120, 580, 26), None),
    ("flower2", circle(490, 560, 30), None),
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

with open(os.path.join(OUT, "gnome.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
