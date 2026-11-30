"""Writes the Camera page: a camera with a lens of three nested rings, a flash, a button and a viewfinder bump on
top, with three sparkles for flashes. The lens rings, flash and button sit inside the body; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/camera.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def rounded(x, y, w, h, r):
    return (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}"
            f"H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def sparkle(cx, cy, r):
    points = []
    for i in range(8):
        radius = r if i % 2 == 0 else r * 0.3
        a = -math.pi / 2 + i * math.pi / 4
        points.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return poly(points)


regions = [
    ("bump", poly([(215, 330), (240, 270), (360, 270), (385, 330)])),
    ("body", rounded(100, 330, 400, 230, 34)),
    ("lens1", circle(300, 445, 88)),
    ("lens2", circle(300, 445, 58)),
    ("lens3", circle(300, 445, 26)),
    ("flash", rounded(135, 355, 70, 34, 8)),
    ("button", circle(435, 372, 18)),
    ("sparkle1", sparkle(110, 190, 46)),
    ("sparkle2", sparkle(300, 150, 36)),
    ("sparkle3", sparkle(490, 210, 42)),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>',
         f'<path data-region="bg" fill="#ffffff" stroke="none" d="M0 0H{W}V{H}H0Z"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "camera.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
