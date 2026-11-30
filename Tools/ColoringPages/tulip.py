"""Writes the Tulip page: two tulips on stems with long leaves, each head in three pointed petals, on the ground.
The petals meet edge to edge; nothing overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/tulip.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
GROUND = 620


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def tulip(cx, top, scale, label):
    """Three petals (left, middle, right) meeting above a stem; returns region entries."""
    s = scale
    def p(x, y):
        return (cx + x * s, top + y * s)
    middle = poly([p(-40, 30), p(0, -60), p(40, 30), p(40, 140), p(0, 170), p(-40, 140)])
    left = poly([p(-80, -10), p(-40, 30), p(-40, 140), p(0, 170), p(-60, 150), p(-80, 80)])
    right = poly([p(80, -10), p(40, 30), p(40, 140), p(0, 170), p(60, 150), p(80, 80)])
    stem_x0, stem_x1 = cx - 10 * s, cx + 10 * s
    stem = poly([(stem_x0, top + 170 * s), (stem_x1, top + 170 * s), (stem_x1, GROUND), (stem_x0, GROUND)])
    leaf = (f"M{stem_x1:.1f} {GROUND - 90 * s:.1f}C{cx + 90 * s:.1f} {GROUND - 140 * s:.1f} {cx + 110 * s:.1f} {GROUND - 230 * s:.1f} "
            f"{cx + 100 * s:.1f} {GROUND - 270 * s:.1f}C{cx + 50 * s:.1f} {GROUND - 230 * s:.1f} {stem_x1 + 6 * s:.1f} {GROUND - 160 * s:.1f} {stem_x1:.1f} {GROUND - 90 * s:.1f}Z")
    return [(f"{label}left", left), (f"{label}middle", middle), (f"{label}right", right), (f"{label}stem", stem), (f"{label}leaf", leaf)]


regions = [("bg", f"M0 0H{W}V{H}H0Z", None), ("ground", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}")]
for name, path in tulip(190, 200, 1.0, "a") + tulip(410, 290, 0.8, "b"):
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

with open(os.path.join(OUT, "tulip.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
