"""Writes the Clock page: a round clock face at ten past ten, with twelve hour marks to color.
Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/clock.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY = 300, 350


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def hand(degrees, length):
    """A pointed hand starting just outside the middle."""
    a = math.radians(degrees)
    ux, uy = math.cos(a), math.sin(a)
    px, py = -uy, ux

    def at(distance, side):
        return (CX + ux * distance + px * side, CY + uy * distance + py * side)

    return poly([at(24, -8), at(length * 0.4, -14), at(length, 0), at(length * 0.4, 14), at(24, 8)])


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", False),
    ("ring", circle(CX, CY, 250) + circle(CX, CY, 212), True),
    ("face", circle(CX, CY, 212), False),
]
for hour in range(12):
    a = math.radians(-90 + hour * 30)
    regions.append((f"hour{hour + 1}", circle(CX + 172 * math.cos(a), CY + 172 * math.sin(a), 17), False))
regions.append(("hourhand", hand(-150, 95), False))
regions.append(("minutehand", hand(-30, 135), False))
regions.append(("middle", circle(CX, CY, 18), False))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, evenodd in regions:
    rule = ' fill-rule="evenodd"' if evenodd else ""
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none"{rule} d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, path, _ in regions:
    if name not in ("bg", "face"):
        lines.append(f'<path d="{path}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "clock.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
