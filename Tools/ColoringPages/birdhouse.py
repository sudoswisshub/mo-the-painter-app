"""Writes the Birdhouse page: a house on a pole with a round door and a perch, a little bird on the ground,
a sun and a cloud. Only the eye sits inside another shape, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/birdhouse.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
GROUND = 640


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(95, 105, 48), None),
    ("cloud", "M400 150A25 25 0 0 1 392 103A35 35 0 0 1 458 89A30 30 0 0 1 507 121A25 25 0 0 1 497 150Z", None),
    ("ground", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("pole", f"M285 520H315V{GROUND}H285Z", None),
    ("roof", "M175 300L425 300L300 190Z", None),
    ("house", "M205 300H395V520H205Z", None),
    ("door", circle(300, 390, 38), None),
    ("perch", "M270 440H330V456H270Z", None),
    ("body", circle(470, 595, 35), None),
    ("head", circle(500, 550, 22), None),
    ("beak", "M522 543L546 552L522 560Z", None),
    ("eye", circle(504, 546, 4), None),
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

with open(os.path.join(OUT, "birdhouse.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
