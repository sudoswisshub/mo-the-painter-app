"""Writes the Caterpillar page: a row of round segments with a smiling head, on a leaf, under a sun.
Only the eyes and spots sit inside other shapes, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/caterpillar.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
Y = 395


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(95, 120, 48), None),
    ("leaf", "M30 530C150 440 450 440 570 530C450 650 150 650 30 530Z", None),
]
for index, x in enumerate([70, 180, 290, 400]):
    regions.append((f"segment{index + 1}", circle(x, Y, 55), None))
    regions.append((f"spot{index + 1}", circle(x, Y, 16), None))
    # Two little legs under each segment, as lines only.
    regions.append((f"legs{index + 1}", None, f"M{x - 20} {Y + 53}V{Y + 70}M{x + 20} {Y + 53}V{Y + 70}"))
regions.append(("head", circle(515, Y, 60), None))
regions.append(("eye1", circle(494, Y - 14, 11), None))
regions.append(("eye2", circle(536, Y - 14, 11), None))
regions.append(("smile", None, f"M488 {Y + 22}Q515 {Y + 50} 542 {Y + 22}"))
regions.append(("antennae", None, f"M495 {Y - 58}Q485 {Y - 100} 465 {Y - 108}M535 {Y - 58}Q545 {Y - 100} 565 {Y - 108}"))
regions.append(("ball1", circle(463, Y - 110, 12), None))
regions.append(("ball2", circle(567, Y - 110, 12), None))
regions.append(("vein", None, "M45 533C200 525 400 525 555 533"))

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

with open(os.path.join(OUT, "caterpillar.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
