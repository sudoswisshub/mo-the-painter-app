"""Writes the Dino Egg page: a big egg cracked across the middle by a zigzag into a top and a bottom piece,
with five spots on the shell, a patch of grass and a few leaves. The spots sit inside the pieces.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/dinoegg.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY, HY, HX = 300, 370, 215, 150
GRASS = 600


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def half_width(y):
    """The egg's half width at height y: a little wider at the bottom than at the top."""
    t = max(-1.0, min(1.0, (y - CY) / HY))
    return HX * math.sqrt(1 - t * t) * (1 + 0.15 * t)


def side(x_sign, y0, y1, n=30):
    return [(CX + x_sign * half_width(y0 + (y1 - y0) * i / n), y0 + (y1 - y0) * i / n) for i in range(n + 1)]


# The crack: a zigzag across the egg, starting and ending on the shell.
crack_y = [CY + (30 if i % 2 else -30) for i in range(9)]
xs_right, xs_left = half_width(crack_y[0]), half_width(crack_y[-1])
zig = []
for i, y in enumerate(crack_y):
    x = CX + xs_right + (-xs_right - xs_left) * i / 8
    zig.append((x, y))


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


# The top piece: down the right side to the crack, along the zigzag to the left side, and back up the left side.
top = side(1, CY - HY, crack_y[0]) + zig + list(reversed(side(-1, CY - HY, crack_y[-1])))
# The bottom piece: along the same zigzag, down the left side, and back up the right side.
bottom = zig + side(-1, crack_y[-1], CY + HY) + list(reversed(side(1, crack_y[0], CY + HY)))

regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("grass", f"M0 {GRASS}H{W}V{H}H0Z"),
    ("top", poly(top)),
    ("bottom", poly(bottom)),
]
for index, (x, y, r) in enumerate([(300, 250, 24), (235, 310, 16), (365, 300, 18), (270, 470, 22), (355, 520, 26)]):
    regions.append((f"spot{index + 1}", circle(x, y, r)))
for index, (x, y, r) in enumerate([(100, 150, 22), (510, 130, 28)]):
    regions.append((f"sun{index + 1}", circle(x, y, r)))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, path in regions:
    if name == "grass":
        lines.append(f'<path d="M0 {GRASS}H{W}"/>')
    elif name != "bg":
        lines.append(f'<path d="{path}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "dinoegg.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
