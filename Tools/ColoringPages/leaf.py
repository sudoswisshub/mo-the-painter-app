"""Writes the Autumn Leaf page: one big leaf in two halves with veins, and two small leaves drifting down.
The veins and stems are lines only; nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/leaf.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def leaf(cx, cy, s, half=None):
    """The leaf with its tip at (cx, cy - 220 s) and its base at (cx, cy + 220 s); half is 'left', 'right' or None."""
    def p(x, y):
        return f"{cx + x * s:.1f} {cy + y * s:.1f}"
    top, bottom = p(0, -220), p(0, 220)
    left = f"M{top}C{p(-130, -140)} {p(-170, 40)} {bottom}Z"
    right = f"M{top}C{p(130, -140)} {p(170, 40)} {bottom}Z"
    if half == "left":
        return left
    if half == "right":
        return right
    return f"M{top}C{p(130, -140)} {p(170, 40)} {bottom}C{p(-170, 40)} {p(-130, -140)} {top}Z"


def veins(cx, cy, s, count):
    lines = [f"M{cx} {cy - 190 * s:.1f}V{cy + 190 * s:.1f}"]
    for i in range(count):
        y = cy - 80 * s + i * 90 * s
        reach = (80 - i * 4) * s
        lines.append(f"M{cx} {y:.1f}L{cx - reach:.1f} {y - 45 * s:.1f}M{cx} {y:.1f}L{cx + reach:.1f} {y - 45 * s:.1f}")
    return "".join(lines)


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("leafleft", leaf(300, 330, 1.0, "left"), None),
    ("leafright", leaf(300, 330, 1.0, "right"), None),
    ("veins", None, veins(300, 330, 1.0, 3)),
    ("stem", None, "M300 550V650"),
    ("small1left", leaf(120, 170, 0.3, "left"), None),
    ("small1right", leaf(120, 170, 0.3, "right"), None),
    ("small2left", leaf(500, 560, 0.28, "left"), None),
    ("small2right", leaf(500, 560, 0.28, "right"), None),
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

with open(os.path.join(OUT, "leaf.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
