"""Writes the Wizard Hat page: a tall pointed hat with a band and a wide brim, three stars on the hat and sparkles
around it. The stars sit inside the hat; the hat, band and brim meet edge to edge.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/wizardhat.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def star(cx, cy, r, points=5, inner=0.45):
    pts = []
    for i in range(points * 2):
        radius = r if i % 2 == 0 else r * inner
        a = -math.pi / 2 + i * math.pi / points
        pts.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return poly(pts)


def rounded(x, y, w, h, r):
    return (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}"
            f"H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("hat", "M340 90C330 190 400 300 440 450H170C215 300 280 210 340 90Z"),
    ("band", poly([(170, 450), (440, 450), (448, 490), (162, 490)])),
    ("brim", rounded(80, 490, 450, 50, 25)),
    ("star1", star(305, 400, 28)),
    ("star2", star(335, 300, 22)),
    ("star3", star(250, 345, 18)),
    ("sparkle1", star(110, 200, 44, 4, 0.28)),
    ("sparkle2", star(500, 160, 36, 4, 0.28)),
    ("sparkle3", star(490, 340, 40, 4, 0.28)),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "wizardhat.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
