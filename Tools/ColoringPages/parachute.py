"""Writes the Parachute page: a round canopy in four panels with strings down to a little basket, and two clouds.
The strings are lines; the panels meet edge to edge, so nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/parachute.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, CY, R = 300, 300, 200


def rounded(x, y, w, h, r):
    return (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}"
            f"H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")


def panel(left, right, n=36):
    """A panel of the dome between two lines running from the top of the canopy down to its edge."""
    def line(offset, reverse):
        steps = range(n, -1, -1) if reverse else range(n + 1)
        return [(CX + offset * math.cos(math.radians(-90 + 90 * i / n)), CY + R * math.sin(math.radians(-90 + 90 * i / n))) for i in steps]
    points = line(left, False) + line(right, True)
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def cloud(x, y):
    return (f"M{x} {y}A24 24 0 0 1 {x - 6} {y - 42}A32 32 0 0 1 {x + 54} {y - 54}"
            f"A28 28 0 0 1 {x + 100} {y - 26}A22 22 0 0 1 {x + 92} {y}Z")


offsets = [-R, -100, 0, 100, R]
regions = [("bg", f"M0 0H{W}V{H}H0Z", None)]
for index in range(4):
    regions.append((f"panel{index + 1}", panel(offsets[index], offsets[index + 1]), None))
regions.append(("basket", rounded(255, 520, 90, 60, 14), None))
regions.append(("cloud1", cloud(60, 120), None))
regions.append(("cloud2", cloud(430, 560), None))
strings = f"M{CX - R} {CY}L{CX - 40} 520M{CX - 100} {CY}L{CX - 15} 520M{CX + 100} {CY}L{CX + 15} 520M{CX + R} {CY}L{CX + 40} 520"
regions.append(("strings", None, strings))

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

with open(os.path.join(OUT, "parachute.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
