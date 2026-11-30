"""Writes the Valentine Card page: an envelope with a flap and a heart on the front, and three hearts floating above.
The flap and the heart sit inside the envelope; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/valentine.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def heart(cx, cy, s):
    p = lambda x, y: f"{cx + x * s:.1f} {cy + y * s:.1f}"
    return (f"M{p(0, 0.9)}C{p(-0.35, 0.62)} {p(-1, 0.18)} {p(-1, -0.3)}C{p(-1, -0.72)} {p(-0.68, -0.95)} {p(-0.38, -0.95)}"
            f"C{p(-0.18, -0.95)} {p(-0.05, -0.84)} {p(0, -0.7)}C{p(0.05, -0.84)} {p(0.18, -0.95)} {p(0.38, -0.95)}"
            f"C{p(0.68, -0.95)} {p(1, -0.72)} {p(1, -0.3)}C{p(1, 0.18)} {p(0.35, 0.62)} {p(0, 0.9)}Z")


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("envelope", "M110 330H490V580H110Z"),
    ("flap", "M110 330L300 475L490 330Z"),
    ("seal", heart(300, 530, 34)),
    ("heart1", heart(130, 230, 44)),
    ("heart2", heart(300, 150, 60)),
    ("heart3", heart(480, 240, 40)),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "valentine.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
