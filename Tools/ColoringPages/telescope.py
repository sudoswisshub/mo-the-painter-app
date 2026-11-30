"""Writes the Telescope page: a telescope in three sections on a tripod, a moon, three sparkles and the ground.
The tripod legs are lines; nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/telescope.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
GROUND = 640
ANGLE = math.radians(-24)
START = (110, 420)


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def sparkle(cx, cy, r):
    points = []
    for i in range(8):
        radius = r if i % 2 == 0 else r * 0.3
        a = -math.pi / 2 + i * math.pi / 4
        points.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def tube(offset, length, width):
    """A rounded-corner-free section of the telescope along its axis, starting offset from the eyepiece."""
    ux, uy = math.cos(ANGLE), math.sin(ANGLE)
    px, py = -uy, ux
    def at(d, s):
        return (START[0] + ux * d + px * s, START[1] + uy * d + py * s)
    points = [at(offset, -width / 2), at(offset + length, -width / 2), at(offset + length, width / 2), at(offset, width / 2)]
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def axis(d, s=0):
    ux, uy = math.cos(ANGLE), math.sin(ANGLE)
    return START[0] + ux * d - uy * s, START[1] + uy * d + ux * s


hub = axis(190, 30)
regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("moon", circle(480, 130, 60), None),
    ("ground", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("eyepiece", tube(0, 70, 36), None),
    ("middle", tube(70, 150, 58), None),
    ("front", tube(220, 150, 80), None),
    ("legs", None, f"M{hub[0]:.1f} {hub[1]:.1f}L{hub[0] - 110:.1f} {GROUND}M{hub[0]:.1f} {hub[1]:.1f}L{hub[0] + 5:.1f} {GROUND}M{hub[0]:.1f} {hub[1]:.1f}L{hub[0] + 120:.1f} {GROUND}"),
    ("sparkle1", sparkle(120, 140, 42), None),
    ("sparkle2", sparkle(300, 90, 34), None),
    ("sparkle3", sparkle(530, 340, 34), None),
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

with open(os.path.join(OUT, "telescope.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
