"""Writes the Bubbles page: eight big round bubbles of different sizes, each with a little shine drawn as a curve.
Easy for the youngest artists: a few large parts and nothing small. Nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/bubbles.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700

BUBBLES = [(150, 180, 70), (370, 130, 50), (480, 300, 80), (260, 330, 95), (110, 440, 45),
           (400, 530, 100), (170, 580, 60), (300, 650, 32)]


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def shine(cx, cy, r):
    """A short curve near the top left, inside the bubble."""
    a0, a1 = math.radians(200), math.radians(250)
    p0 = (cx + 0.68 * r * math.cos(a0), cy + 0.68 * r * math.sin(a0))
    p1 = (cx + 0.68 * r * math.cos(a1), cy + 0.68 * r * math.sin(a1))
    return f"M{p0[0]:.1f} {p0[1]:.1f}A{0.68 * r:.1f} {0.68 * r:.1f} 0 0 1 {p1[0]:.1f} {p1[1]:.1f}"


lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>',
         f'<path data-region="bg" fill="#ffffff" stroke="none" d="M0 0H{W}V{H}H0Z"/>']
for index, (x, y, r) in enumerate(BUBBLES):
    lines.append(f'<path data-region="bubble{index + 1}" fill="#ffffff" stroke="none" d="{circle(x, y, r)}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for x, y, r in BUBBLES:
    lines.append(f'<path d="{circle(x, y, r)}"/>')
    lines.append(f'<path d="{shine(x, y, r)}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "bubbles.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
