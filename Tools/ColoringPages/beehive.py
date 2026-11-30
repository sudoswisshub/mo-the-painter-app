"""Writes the Beehive page: a straw beehive of four rounded bands with a dome on top and a round door, with three
bees (each a body and a wing) flying around it and a patch of grass. The door sits inside the lowest band.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/beehive.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
GROUND = 580


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def rounded(x, y, w, h, r):
    return (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}"
            f"H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")


def ellipse(cx, cy, rx, ry):
    return f"M{cx + rx} {cy}A{rx} {ry} 0 1 1 {cx - rx} {cy}A{rx} {ry} 0 1 1 {cx + rx} {cy}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("grass", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("band1", rounded(155, 470, 290, 110, 30), None),
    ("door", circle(300, 530, 30), None),
    ("band2", rounded(180, 390, 240, 80, 26), None),
    ("band3", rounded(205, 315, 190, 75, 26), None),
    ("dome", "M230 315A70 70 0 0 1 370 315Z", None),
]
stripes = []
for index, (x, y) in enumerate([(100, 200), (500, 290), (95, 420)]):
    regions.append((f"bee{index + 1}", ellipse(x, y, 32, 22), None))
    regions.append((f"wingl{index + 1}", ellipse(x - 14, y - 36, 12, 18), None))
    regions.append((f"wingr{index + 1}", ellipse(x + 14, y - 36, 12, 18), None))
    stripes.append(f"M{x - 8} {y - 17}V{y + 17}M{x + 10} {y - 18}V{y + 18}")

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, _ in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, path, outline in regions:
    if name != "bg":
        lines.append(f'<path d="{outline or path}"/>')
lines.append(f'<path d="{"".join(stripes)}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "beehive.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
