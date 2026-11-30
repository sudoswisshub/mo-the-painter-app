"""Writes the Slide page: a playground slide with three steps up to a platform, a curved slide down, ground and a sun.
The pieces sit edge to edge, so nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/slide.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
GROUND = 580


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def block(x0, x1, top):
    return f"M{x0} {GROUND}V{top}H{x1}V{GROUND}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(500, 120, 52), None),
    ("ground", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("step1", block(60, 120, 500), None),
    ("step2", block(120, 180, 420), None),
    ("step3", block(180, 240, 340), None),
    ("platform", block(240, 360, 260), None),
    ("slide", f"M360 260C455 260 520 450 590 {GROUND}H360Z", None),
    ("flag", "M300 260V190L350 215L300 240Z", None),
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

with open(os.path.join(OUT, "slide.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
