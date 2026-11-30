"""Writes the Hot Chocolate page: a mug with a handle, hot chocolate to color on top with three marshmallows,
a heart on the side and three curls of steam. The marshmallows sit inside the drink and the steam is lines.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/hotchocolate.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def heart(cx, cy, s):
    p = lambda x, y: f"{cx + x * s:.1f} {cy + y * s:.1f}"
    return (f"M{p(0, 0.9)}C{p(-0.35, 0.62)} {p(-1, 0.18)} {p(-1, -0.3)}C{p(-1, -0.72)} {p(-0.68, -0.95)} {p(-0.38, -0.95)}"
            f"C{p(-0.18, -0.95)} {p(-0.05, -0.84)} {p(0, -0.7)}C{p(0.05, -0.84)} {p(0.18, -0.95)} {p(0.38, -0.95)}"
            f"C{p(0.68, -0.95)} {p(1, -0.72)} {p(1, -0.3)}C{p(1, 0.18)} {p(0.35, 0.62)} {p(0, 0.9)}Z")


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    # The drink's surface is the whole ellipse; the mug's side starts at the ellipse's lower edge.
    ("drink", "M170 330A125 30 0 1 1 420 330A125 30 0 1 1 170 330Z", None),
    ("mug", "M170 330A125 30 0 0 0 420 330V520A40 40 0 0 1 380 560H210A40 40 0 0 1 170 520Z", None),
    ("handle", "M420 385C525 370 525 520 420 505V472C478 480 478 412 420 418Z", None),
    ("marshmallow1", circle(248, 322, 18), None),
    ("marshmallow2", circle(298, 330, 18), None),
    ("marshmallow3", circle(348, 319, 17), None),
    ("heart", heart(295, 450, 42), None),
    ("steam", None, "M230 250Q205 215 230 185T230 130M295 250Q270 215 295 185T295 130M360 250Q335 215 360 185T360 130"),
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

with open(os.path.join(OUT, "hotchocolate.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
