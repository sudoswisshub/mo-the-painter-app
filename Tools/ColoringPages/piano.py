"""Writes the Piano page: a row of seven white keys with five black keys between them and three music notes above. The white keys are cut away where the black keys sit, so nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/piano.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
LEFT, KEY, TOP, BOTTOM, BLACK_H, BLACK_W = 55, 70, 330, 600, 160, 40
BLACK_AT = {1, 2, 4, 5, 6}  # a black key sits on the line between white key k-1 and k


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


regions = [("bg", f"M0 0H{W}V{H}H0Z")]
for k in range(7):
    x = LEFT + k * KEY
    cut = BLACK_W / 2
    points = []
    left_notch, right_notch = k in BLACK_AT, (k + 1) in BLACK_AT
    points.append((x + (cut if left_notch else 0), TOP))
    points.append((x + KEY - (cut if right_notch else 0), TOP))
    if right_notch:
        points += [(x + KEY - cut, TOP + BLACK_H), (x + KEY, TOP + BLACK_H)]
    points += [(x + KEY, BOTTOM), (x, BOTTOM)]
    if left_notch:
        points += [(x, TOP + BLACK_H), (x + cut, TOP + BLACK_H)]
    regions.append((f"white{k + 1}", poly(points)))
for k in sorted(BLACK_AT):
    x = LEFT + k * KEY
    regions.append((f"black{k}", poly([(x - BLACK_W / 2, TOP), (x + BLACK_W / 2, TOP), (x + BLACK_W / 2, TOP + BLACK_H), (x - BLACK_W / 2, TOP + BLACK_H)])))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
for x, y in [(130, 230), (300, 190), (470, 240)]:
    # Each note is a head region plus a stem and flag drawn as lines.
    lines.append(f'<path d="{circle(x, y, 20)}"/>')
    lines.append(f'<path d="M{x + 20} {y}V{y - 90}"/>')
    lines.append(f'<path d="M{x + 20} {y - 90}Q{x + 55} {y - 70} {x + 45} {y - 40}"/>')
lines.append('</g>')
lines.append('</svg>')

# The note heads are regions too, so each one can be colored.
svg = "\n".join(lines) + "\n"
heads = "".join(f'<path data-region="note{i + 1}" fill="#ffffff" stroke="none" d="{circle(x, y, 20)}"/>\n'
                for i, (x, y) in enumerate([(130, 230), (300, 190), (470, 240)]))
marker = '<g fill="none" stroke="#111111"'
svg = svg.replace(marker, heads + marker, 1)

with open(os.path.join(OUT, "piano.svg"), "w") as f:
    f.write(svg)
