"""Writes the Ferris Wheel page: a big wheel in eight sections, eight round cars around it, a hub and two legs down
to the ground. Each section between two spokes is its own piece to color; the legs are lines, and nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/ferriswheel.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY, R = 300, 320, 170
GROUND = 640


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("ground", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("legs", None, f"M{CX} {CY}L{CX - 110} {GROUND}M{CX} {CY}L{CX + 110} {GROUND}"),
    ("hub", circle(CX, CY, 22), None),
]
def section(start, end):
    """The part of the wheel between two spokes, from the hub out to the rim."""
    a0, a1 = math.radians(start), math.radians(end)
    def at(radius, a):
        return f"{CX + radius * math.cos(a):.1f} {CY + radius * math.sin(a):.1f}"
    return f"M{at(22, a0)}L{at(R, a0)}A{R} {R} 0 0 1 {at(R, a1)}L{at(22, a1)}A22 22 0 0 0 {at(22, a0)}Z"


for index in range(8):
    start = 45 * index - 22.5
    regions.append((f"section{index + 1}", section(start, start + 45), None))
    a = math.radians(45 * index)
    regions.append((f"car{index + 1}", circle(CX + (R + 28) * math.cos(a), CY + (R + 28) * math.sin(a), 28), None))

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

with open(os.path.join(OUT, "ferriswheel.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
