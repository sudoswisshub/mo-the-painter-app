"""Writes the Igloo page: a dome of three rounded bands with an arched door, snowy ground and falling snow.
Every brick is its own piece to color; the door sits inside the top of the dome.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/igloo.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
CX, GROUND = 300, 520


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def sector(outer, inner, start, end):
    """A piece of the half ring above the ground, between two angles (0 is the right side, 180 the left)."""
    def point(radius, degrees):
        a = math.radians(degrees)
        return f"{CX + radius * math.cos(a):.1f} {GROUND - radius * math.sin(a):.1f}"
    return (f"M{point(outer, start)}A{outer} {outer} 0 0 0 {point(outer, end)}"
            f"L{point(inner, end)}A{inner} {inner} 0 0 1 {point(inner, start)}Z")


def band(outer, inner):
    """The half ring above the ground between two radii."""
    return (f"M{CX - outer} {GROUND}A{outer} {outer} 0 0 1 {CX + outer} {GROUND}"
            f"H{CX + inner}A{inner} {inner} 0 0 0 {CX - inner} {GROUND}Z")


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("snow", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("cap", f"M{CX - 100} {GROUND}A100 100 0 0 1 {CX + 100} {GROUND}Z", None),
    ("door", f"M{CX - 45} {GROUND}V465A45 45 0 0 1 {CX + 45} 465V{GROUND}Z", None),
]
for row, (outer, inner, cuts) in enumerate([(220, 160, list(range(0, 181, 20))), (160, 100, [0] + list(range(10, 180, 20)) + [180])]):
    # Each brick is a piece of the half ring; the second row is staggered so the joins don't line up.
    for index in range(len(cuts) - 1):
        regions.append((f"brick{row + 1}_{index + 1}", sector(outer, inner, cuts[index], cuts[index + 1]), None))
for index, (x, y, r) in enumerate([(90, 120, 22), (210, 200, 16), (400, 130, 26), (520, 230, 18), (130, 330, 14), (545, 300, 20)]):
    regions.append((f"flake{index + 1}", circle(x, y, r), None))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, _ in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, path, outline in regions:
    if name != "bg":
        lines.append(f'<path d="{outline or path}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "igloo.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
