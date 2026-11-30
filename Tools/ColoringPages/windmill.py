"""Writes the Windmill page: a tower with four sails on flat ground, under a sun and a cloud.
The tower's and roof's outlines stop where the sails pass in front of them.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/windmill.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def poly(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def sail(hub, angle):
    """A sail pointing out from the hub: narrow at the hub, wider at the tip."""
    ux, uy = math.cos(angle), math.sin(angle)
    px, py = -uy, ux

    def at(distance, side):
        return (hub[0] + ux * distance + px * side, hub[1] + uy * distance + py * side)

    return [at(22, -8), at(190, -26), at(190, 26), at(22, 8)]


def visible_parts(a, b, shapes):
    """The parts of the segment a-b outside every convex polygon in shapes, as (start, end) points."""
    cuts = []
    for shape in shapes:
        # Cyrus–Beck: the interval of the segment inside this convex polygon.
        sign = 1 if sum((q[0] - p[0]) * (q[1] + p[1]) for p, q in zip(shape, shape[1:] + shape[:1])) < 0 else -1
        lo, hi = 0.0, 1.0
        dx, dy = b[0] - a[0], b[1] - a[1]
        for p, q in zip(shape, shape[1:] + shape[:1]):
            # Inside is to the left of each edge (for sign = 1).
            ex, ey = (q[0] - p[0]) * sign, (q[1] - p[1]) * sign
            num = ex * (a[1] - p[1]) - ey * (a[0] - p[0])
            den = ex * dy - ey * dx
            if abs(den) < 1e-9:
                if num < 0:
                    lo, hi = 1.0, 0.0
                    break
                continue
            t = -num / den
            if den > 0:
                lo = max(lo, t)
            else:
                hi = min(hi, t)
        if lo < hi:
            cuts.append((lo, hi))
    cuts.sort()
    parts, start = [], 0.0
    for lo, hi in cuts:
        if lo > start:
            parts.append((start, lo))
        start = max(start, hi)
    if start < 1.0:
        parts.append((start, 1.0))
    point = lambda t: (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
    return [(point(s), point(e)) for s, e in parts if e - s > 1e-4]


def open_outline(points, shapes):
    """The closed polygon's edges as path data, leaving out whatever the shapes cover."""
    out = []
    for p, q in zip(points, points[1:] + points[:1]):
        out += [f"M{s[0]:.1f} {s[1]:.1f}L{e[0]:.1f} {e[1]:.1f}" for s, e in visible_parts(p, q, shapes)]
    return "".join(out)


hub = (300, 300)
sails = [sail(hub, math.radians(45 + 90 * index)) for index in range(4)]
tower = [(245, 305), (355, 305), (382, 600), (218, 600)]
roof = [(235, 305), (365, 305), (300, 225)]

regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(110, 110, 50), circle(110, 110, 50)),
    ("cloud", "M400 90A25 25 0 0 1 392 43A35 35 0 0 1 458 29A30 30 0 0 1 507 61A25 25 0 0 1 497 90Z", None),
    ("ground", f"M0 600H{W}V{H}H0Z", f"M0 600H{W}"),
    ("tower", poly(tower), open_outline(tower, sails)),
    ("roof", poly(roof), open_outline(roof, sails)),
    ("door", "M278 600L278 530Q300 500 322 530L322 600Z", None),
    ("window", circle(300, 440, 24), None),
]
for index, shape in enumerate(sails):
    regions.append((f"sail{index + 1}", poly(shape), None))
regions.append(("hub", circle(hub[0], hub[1], 16), None))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, _ in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, path, outline in regions:
    if name == "bg":
        continue
    lines.append(f'<path d="{outline or path}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "windmill.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
