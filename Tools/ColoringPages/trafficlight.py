"""Writes the Traffic Light page: a signal with red, yellow and green lamps on a pole, with two clouds.
Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/trafficlight.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def rounded(x, y, w, h, r):
    return (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}"
            f"H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")


def cloud(x, y):
    """A puffy cloud with its left end at x and its flat bottom at y."""
    return (f"M{x} {y}A25 25 0 0 1 {x - 8} {y - 47}A35 35 0 0 1 {x + 58} {y - 61}"
            f"A30 30 0 0 1 {x + 107} {y - 29}A25 25 0 0 1 {x + 97} {y}Z")


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("cloud1", cloud(60, 130)),
    ("cloud2", cloud(445, 210)),
    ("ground", f"M0 620H{W}V{H}H0Z"),
    ("pole", "M280 440H320V620H280Z"),
    ("housing", rounded(215, 100, 170, 340, 34)),
    ("red", circle(300, 175, 40)),
    ("yellow", circle(300, 270, 40)),
    ("green", circle(300, 365, 40)),
]
outlines = {"ground": f"M0 620H{W}"}

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, path in regions:
    if name != "bg":
        lines.append(f'<path d="{outlines.get(name, path)}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "trafficlight.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
