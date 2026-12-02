"""Writes the Witch page: a friendly witch in a pointed hat riding a broom, with stars around her. Every shape is a
closed region of its own; the face details sit inside the head.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/witch.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def star(cx, cy, r, points=5, inner=0.45):
    pts = []
    for i in range(points * 2):
        radius = r if i % 2 == 0 else r * inner
        a = -math.pi / 2 + i * math.pi / points
        pts.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return poly(pts)


# (name, closed path, open outline or None)
regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("hair", "M280 252C238 252 222 305 232 352C250 344 264 336 270 326Z", None),
    ("bristles", "M104 488L40 452L58 490L26 520L64 528L48 560L108 520Z", None),
    ("handle", poly([(90, 490), (500, 462), (504, 486), (94, 514)]), None),
    ("binding", poly([(104, 490), (124, 489), (128, 516), (108, 517)]), None),
    ("dress", "M262 328C238 380 205 430 190 484L400 469C395 420 372 365 340 328Z", None),
    ("sleeve", "M292 346C335 350 358 400 352 458L322 458C326 418 312 392 286 378Z", None),
    ("boot", poly([(385, 469), (392, 430), (425, 424), (470, 452), (474, 466)]), None),
    ("head", circle(310, 278, 48), None),
    ("eye1", circle(296, 272, 7), None),
    ("eye2", circle(326, 272, 7), None),
    ("nose", circle(336, 288, 6), None),
    ("smile", None, "M296 298Q312 312 328 298"),
    ("hat", "M312 64C296 120 345 160 364 198H256C272 150 300 118 312 64Z", None),
    ("band", poly([(256, 196), (364, 196), (367, 215), (253, 215)]), None),
    ("brim", "M205 224Q310 198 415 224Q310 250 205 224Z", None),
    ("star1", star(110, 150, 34), None),
    ("star2", star(490, 130, 30), None),
    ("star3", star(500, 330, 26), None),
    ("star4", star(120, 640, 26), None),
    ("sparkle1", star(470, 600, 34, 4, 0.28), None),
    ("sparkle2", star(200, 90, 26, 4, 0.28), None),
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

with open(os.path.join(OUT, "witch.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
