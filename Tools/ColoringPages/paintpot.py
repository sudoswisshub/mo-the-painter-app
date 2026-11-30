"""Writes the Paint Pot page: a pot of paint seen a little from above, with a handle, paint to color on top,
a brush, and three splashes. Nothing overlaps; the handle is a line.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/paintpot.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    # The surface of the paint is the whole ellipse; the pot's side starts at the ellipse's lower edge.
    ("paint", "M170 330A130 36 0 1 1 430 330A130 36 0 1 1 170 330Z", None),
    ("pot", "M170 330A130 36 0 0 0 430 330V540A130 36 0 0 1 170 540Z", None),
    ("handle", None, "M170 330C150 170 450 170 430 330"),
    # A brush lying across the front: a handle, a metal band and bristles.
    ("brushhandle", poly([(60, 640), (280, 600), (284, 622), (64, 662)]), None),
    ("band", poly([(280, 600), (320, 593), (324, 615), (284, 622)]), None),
    ("bristles", "M320 593C350 585 380 600 395 622C380 640 350 645 324 615Z", None),
    ("splash1", circle(520, 450, 34), None),
    ("splash2", circle(80, 470, 24), None),
    ("splash3", circle(500, 560, 20), None),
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

with open(os.path.join(OUT, "paintpot.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
