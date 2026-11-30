"""Writes the Teapot page: a round teapot with a lid and knob, a spout, a handle, a heart on the front, three curls of
steam and a cup beside it. The heart sits inside the teapot; the steam is lines.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/teapot.py ColorBuddySwift/ColoringPages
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
    ("knob", circle(280, 252, 18), None),
    ("lid", "M205 330A75 45 0 0 1 355 330Z", None),
    ("body", "M170 330H390C450 330 470 420 440 490C420 540 360 560 280 560C200 560 140 540 120 490C90 420 110 330 170 330Z", None),
    ("heart", heart(280, 450, 46), None),
    ("spout", "M452 445C490 440 520 410 535 350L560 360C550 440 500 500 448 495Z", None),
    ("handle", "M104 408C30 390 20 520 118 524V496C72 492 72 430 104 440Z", None),
    ("cup", "M470 600H570V620A50 22 0 0 1 470 620Z", None),
    ("steam", None, "M230 285Q205 250 230 220T230 165M290 190Q265 160 290 130T290 80M350 285Q325 250 350 220T350 165"),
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

with open(os.path.join(OUT, "teapot.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
