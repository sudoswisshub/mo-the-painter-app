"""Writes the Beach Ball page: a ball of six curved panels on the sand, with a sun and a shell.
Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/beachball.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY, R = 300, 360, 200
SAND = 560


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def panel(left, right, n=36):
    """The curved panel between two lines running from the top of the ball to the bottom."""
    def line(offset, reverse):
        steps = range(n, -1, -1) if reverse else range(n + 1)
        return [(CX + offset * math.cos(math.radians(-90 + 180 * i / n)), CY + R * math.sin(math.radians(-90 + 180 * i / n))) for i in steps]
    points = line(left, False) + line(right, True)
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


offsets = [-R, -133, -67, 0, 67, 133, R]
regions = [
    ("bg", f"M0 0H{W}V{H}H0Z"),
    ("sun", circle(100, 110, 50)),
    ("sand", f"M0 {SAND}H{W}V{H}H0Z"),
]
for index in range(6):
    regions.append((f"panel{index + 1}", panel(offsets[index], offsets[index + 1])))
regions.append(("shell", circle(500, 630, 28)))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, path in regions:
    if name == "sand":
        lines.append(f'<path d="M0 {SAND}H{W}"/>')
    elif name != "bg":
        lines.append(f'<path d="{path}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "beachball.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
