"""Writes the Spider page: a friendly spider hanging on its thread, with a round body, a head with two eyes
and eight legs. The legs and thread are lines only; the eyes sit inside the head.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/spider.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


legs = []
for (sx, sy), (kx, ky), (fx, fy) in [((228, 360), (150, 290), (95, 345)),
                                      ((216, 400), (125, 355), (70, 425)),
                                      ((218, 440), (125, 445), (80, 520)),
                                      ((236, 478), (150, 535), (115, 615))]:
    legs.append(f"M{sx} {sy}Q{kx} {ky} {fx} {fy}")
    legs.append(f"M{W - sx} {sy}Q{W - kx} {ky} {W - fx} {fy}")

regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("abdomen", circle(300, 405, 100), None),
    ("head", circle(300, 250, 48), None),
    ("eye1", circle(283, 245, 9), None),
    ("eye2", circle(317, 245, 9), None),
    ("legs", None, "".join(legs)),
    ("thread", None, "M300 0V202"),
    ("smile", None, "M283 270Q300 285 317 270"),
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

with open(os.path.join(OUT, "spider.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
