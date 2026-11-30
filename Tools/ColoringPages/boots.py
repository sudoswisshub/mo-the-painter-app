"""Writes the Rain Boots page: a pair of boots with cuffs and a heart on each, a puddle and falling raindrops.
The hearts sit inside the boots; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/boots.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def heart(cx, cy, s):
    p = lambda x, y: f"{cx + x * s:.1f} {cy + y * s:.1f}"
    return (f"M{p(0, 0.9)}C{p(-0.35, 0.62)} {p(-1, 0.18)} {p(-1, -0.3)}C{p(-1, -0.72)} {p(-0.68, -0.95)} {p(-0.38, -0.95)}"
            f"C{p(-0.18, -0.95)} {p(-0.05, -0.84)} {p(0, -0.7)}C{p(0.05, -0.84)} {p(0.18, -0.95)} {p(0.38, -0.95)}"
            f"C{p(0.68, -0.95)} {p(1, -0.72)} {p(1, -0.3)}C{p(1, 0.18)} {p(0.35, 0.62)} {p(0, 0.9)}Z")


def drop(x, y):
    return (f"M{x} {y - 28}C{x + 6} {y - 14} {x + 16} {y - 6} {x + 16} {y + 6}A16 16 0 0 1 {x - 16} {y + 6}"
            f"C{x - 16} {y - 6} {x - 6} {y - 14} {x} {y - 28}Z")


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def boot(shift):
    """A boot facing right, moved right by shift."""
    def shape(points):
        return poly([(x + shift, y) for x, y in points])
    return (shape([(110, 340), (220, 340), (220, 480), (280, 495), (290, 555), (110, 555)]),
            shape([(110, 305), (220, 305), (220, 340), (110, 340)]),
            heart(165 + shift, 430, 24))


regions = [("bg", f"M0 0H{W}V{H}H0Z")]
for index, shift in enumerate([30, 290]):
    body, cuff, mark = boot(shift)
    regions += [(f"boot{index + 1}", body), (f"cuff{index + 1}", cuff), (f"heart{index + 1}", mark)]
regions.append(("puddle", "M70 600A230 32 0 1 1 530 600A230 32 0 1 1 70 600Z"))
for index, (x, y) in enumerate([(120, 150), (300, 100), (470, 170), (210, 230), (400, 250)]):
    regions.append((f"drop{index + 1}", drop(x, y)))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "boots.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
