"""Writes the Easter Basket page: a basket with three eggs, a weave across the front, two flowers and a sun.
The weave is lines; nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/easterbasket.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
GROUND = 580


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def egg(cx, cy):
    """An egg: wider at the bottom than the top."""
    return (f"M{cx} {cy - 54}C{cx + 30} {cy - 54} {cx + 42} {cy - 10} {cx + 42} {cy + 14}"
            f"C{cx + 42} {cy + 38} {cx + 24} {cy + 54} {cx} {cy + 54}C{cx - 24} {cy + 54} {cx - 42} {cy + 38} {cx - 42} {cy + 14}"
            f"C{cx - 42} {cy - 10} {cx - 30} {cy - 54} {cx} {cy - 54}Z")


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(100, 110, 50), None),
    ("ground", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("egg1", egg(215, 310), None),
    ("egg2", egg(300, 300), None),
    ("egg3", egg(385, 315), None),
    ("basket", "M140 380H460L430 570H170Z", None),
    ("weave", None, "M155 450H445M162 510H438"),
    ("flower1", circle(70, 520, 24), None),
    ("flower2", circle(530, 510, 28), None),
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

with open(os.path.join(OUT, "easterbasket.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
