"""Writes the 1 2 3 page: the numbers one, two and three in big blocky digits, each stroke its own piece to color,
with a few stars. The strokes stop a little short of each other, so nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/numbers.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700
T = 28          # how thick each stroke is
SPAN = 120      # how long each stroke is
GAP = 10        # the space left where strokes meet


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def horizontal(x, y):
    """A stroke running left to right, with pointed ends, from (x, y) at its left tip."""
    return poly([(x, y), (x + T / 2, y - T / 2), (x + SPAN - T / 2, y - T / 2), (x + SPAN, y), (x + SPAN - T / 2, y + T / 2), (x + T / 2, y + T / 2)])


def vertical(x, y):
    """A stroke running top to bottom, with pointed ends, from (x, y) at its top tip."""
    return poly([(x, y), (x + T / 2, y + T / 2), (x + T / 2, y + SPAN - T / 2), (x, y + SPAN), (x - T / 2, y + SPAN - T / 2), (x - T / 2, y + T / 2)])


def star(cx, cy, r):
    pts = []
    for i in range(10):
        radius = r if i % 2 == 0 else r * 0.45
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((cx + radius * math.cos(a), cy + radius * math.sin(a)))
    return poly(pts)


# Which strokes each digit uses: a top, b top right, c bottom right, d bottom, e bottom left, f top left, g middle.
DIGITS = {"1": "bc", "2": "abged", "3": "abgcd"}
regions = [("bg", f"M0 0H{W}V{H}H0Z")]
for digit, x0 in [("1", 40), ("2", 220), ("3", 400)]:
    left, right = x0, x0 + SPAN
    top_y = 250
    mid_y = top_y + SPAN + GAP
    bot_y = mid_y + SPAN + GAP
    # A stroke is placed so its tips sit GAP away from the next stroke's tips.
    strokes = {
        "a": horizontal(left + GAP, top_y),
        "g": horizontal(left + GAP, mid_y),
        "d": horizontal(left + GAP, bot_y),
        "f": vertical(left, top_y + GAP),
        "b": vertical(right + GAP, top_y + GAP),
        "e": vertical(left, mid_y + GAP),
        "c": vertical(right + GAP, mid_y + GAP),
    }
    for stroke in DIGITS[digit]:
        regions.append((f"digit{digit}_{stroke}", strokes[stroke]))
for index, (x, y, r) in enumerate([(90, 100, 36), (300, 70, 28), (510, 120, 38), (150, 660, 28), (470, 660, 34)]):
    regions.append((f"star{index + 1}", star(x, y, r)))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "numbers.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
