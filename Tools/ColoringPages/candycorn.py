"""Writes the Candy Corn page: one big and two small pieces of candy corn, each in three bands (tip, middle and base),
standing on a table. The bands meet edge to edge; nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/candycorn.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
TABLE = 580


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def corn(cx, width, height, label):
    """A candy corn standing on the table, as a triangle cut into three bands."""
    top = TABLE - height

    def half(y):
        return width / 2 * (y - top) / height

    cuts = [top, top + height * 0.35, top + height * 0.68, TABLE]
    tip = poly([(cx, cuts[0]), (cx + half(cuts[1]), cuts[1]), (cx - half(cuts[1]), cuts[1])])
    middle = poly([(cx - half(cuts[1]), cuts[1]), (cx + half(cuts[1]), cuts[1]), (cx + half(cuts[2]), cuts[2]), (cx - half(cuts[2]), cuts[2])])
    base = poly([(cx - half(cuts[2]), cuts[2]), (cx + half(cuts[2]), cuts[2]), (cx + half(cuts[3]), cuts[3]), (cx - half(cuts[3]), cuts[3])])
    return [(f"{label}tip", tip), (f"{label}middle", middle), (f"{label}base", base)]


regions = [("bg", f"M0 0H{W}V{H}H0Z", None), ("table", f"M0 {TABLE}H{W}V{H}H0Z", f"M0 {TABLE}H{W}")]
for name, path in corn(300, 260, 400, "big") + corn(105, 120, 190, "left") + corn(495, 120, 190, "right"):
    regions.append((name, path, None))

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

with open(os.path.join(OUT, "candycorn.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
