"""Writes the Fun group's pattern pages: a stained glass window and a patchwork quilt, made of many
small parts to fill. The shapes come from fixed seeds, so running this again gives the same pages.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/patterns.py ColorBuddySwift/ColoringPages
"""
import math, random, sys
import numpy as np
from scipy.spatial import Voronoi

OUT = sys.argv[1]


def d(points):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + "Z"


def page(width, height, regions, outlines, thick=()):
    lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}">',
             f'<rect x="0" y="0" width="{width}" height="{height}" fill="#ffffff"/>']
    for name, path, evenodd in regions:
        rule = ' fill-rule="evenodd"' if evenodd else ""
        lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none"{rule} d="{path}"/>')
    lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
    lines += [f'<path d="{path}"/>' for path in outlines]
    lines.append('</g>')
    if thick:
        lines.append('<g fill="none" stroke="#111111" stroke-width="12" stroke-linejoin="round" stroke-linecap="round">')
        lines += [f'<path d="{path}"/>' for path in thick]
        lines.append('</g>')
    lines.append('</svg>')
    return "\n".join(lines) + "\n"


def clip(polygon, window):
    """Sutherland–Hodgman: the part of a polygon inside a convex, counter-clockwise window."""
    def inside(p, a, b):
        return (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0]) >= 0

    def cross_point(p, q, a, b):
        x1, y1, x2, y2, x3, y3, x4, y4 = *p, *q, *a, *b
        den = (x1 - x2) * (y3 - y4) - (y1 - y2) * (x3 - x4)
        t = ((x1 - x3) * (y3 - y4) - (y1 - y3) * (x3 - x4)) / den
        return (x1 + t * (x2 - x1), y1 + t * (y2 - y1))

    out = polygon
    for i in range(len(window)):
        a, b = window[i], window[(i + 1) % len(window)]
        source, out = out, []
        for j in range(len(source)):
            p, q = source[j], source[(j + 1) % len(source)]
            if inside(q, a, b):
                if not inside(p, a, b):
                    out.append(cross_point(p, q, a, b))
                out.append(q)
            elif inside(p, a, b):
                out.append(cross_point(p, q, a, b))
        if not out:
            return []
    return out


def area(polygon):
    return abs(sum(x0 * y1 - x1 * y0 for (x0, y0), (x1, y1) in zip(polygon, polygon[1:] + polygon[:1]))) / 2


# MARK: Stained glass: an arched window of irregular panes.

def stained_glass():
    W, H = 600, 700
    left, right, bottom, spring = 90, 510, 640, 330
    radius = (right - left) / 2
    cx = (left + right) / 2
    # The window outline, counter-clockwise in screen coordinates (y down): along the bottom, up the
    # right side, over the arch, down the left side.
    arch = [(cx + radius * math.cos(a), spring - radius * math.sin(a)) for a in np.linspace(0, math.pi, 40)]
    window = [(left, bottom), (right, bottom)] + arch + [(left, spring)]
    window = window[::-1]  # clockwise in y-down is counter-clockwise for the clip test
    if sum((b[0] - a[0]) * (b[1] + a[1]) for a, b in zip(window, window[1:] + window[:1])) > 0:
        window = window[::-1]

    rng = random.Random(7)
    seeds = []
    while len(seeds) < 34:
        x, y = rng.uniform(left, right), rng.uniform(spring - radius, bottom)
        if (y < spring and math.hypot(x - cx, y - spring) > radius - 10) or y > bottom - 10:
            continue
        if all(math.hypot(x - sx, y - sy) > 62 for sx, sy in seeds):
            seeds.append((x, y))
    # Far-away mirror points close every cell, so each one is a finite polygon.
    far = [(-2000, -2000), (2600, -2000), (-2000, 2700), (2600, 2700)]
    vor = Voronoi(np.array(seeds + far))

    regions = [("bg", f"M0 0H{W}V{H}H0Z", False)]
    outlines = []
    count = 0
    for index in range(len(seeds)):
        cell = vor.regions[vor.point_region[index]]
        if -1 in cell or not cell:
            continue
        polygon = clip([tuple(vor.vertices[v]) for v in cell], window)
        if len(polygon) < 3 or area(polygon) < 400:
            continue
        count += 1
        regions.append((f"pane{count}", d(polygon), False))
        outlines.append(d(polygon))
    return page(W, H, regions, outlines, thick=[d(window)]), count


# MARK: Quilt: a 4 × 4 grid of patchwork blocks inside a border.

def quilt():
    S, margin, n = 600, 36, 4
    block = (S - margin * 2) / n
    regions = [("border", f"M0 0H{S}V{S}H0Z M{margin} {margin}V{S - margin}H{S - margin}V{margin}Z", True)]
    outlines = []
    count = 0

    def add(points):
        nonlocal count
        count += 1
        regions.append((f"patch{count}", d(points), False))
        outlines.append(d(points))

    for row in range(n):
        for col in range(n):
            x0, y0 = margin + col * block, margin + row * block
            x1, y1 = x0 + block, y0 + block
            mx, my = (x0 + x1) / 2, (y0 + y1) / 2
            kind = (row + col * 2) % 3
            if kind == 0:
                # Hourglass: four triangles meeting in the middle.
                for a, b in [((x0, y0), (x1, y0)), ((x1, y0), (x1, y1)), ((x1, y1), (x0, y1)), ((x0, y1), (x0, y0))]:
                    add([a, b, (mx, my)])
            elif kind == 1:
                # Diamond in a square: a diamond and four corner triangles.
                add([(mx, y0), (x1, my), (mx, y1), (x0, my)])
                add([(x0, y0), (mx, y0), (x0, my)])
                add([(x1, y0), (x1, my), (mx, y0)])
                add([(x1, y1), (mx, y1), (x1, my)])
                add([(x0, y1), (x0, my), (mx, y1)])
            else:
                # Half-square triangles, the diagonal turning with the block.
                if (row + col) % 2:
                    add([(x0, y0), (x1, y0), (x0, y1)])
                    add([(x1, y0), (x1, y1), (x0, y1)])
                else:
                    add([(x0, y0), (x1, y1), (x0, y1)])
                    add([(x0, y0), (x1, y0), (x1, y1)])
    return page(S, S, regions, outlines, thick=[f"M{margin} {margin}H{S - margin}V{S - margin}H{margin}Z"]), count


for name, (svg, count) in [("stainedglass", stained_glass()), ("quilt", quilt())]:
    open(f"{OUT}/{name}.svg", "w").write(svg)
    print(name, count, "parts")


# MARK: Honeycomb: hexagons that share their edges.

def honeycomb():
    W, H, r = 600, 700, 52  # r: centre to corner
    w = math.sqrt(3) * r
    regions = [("bg", f"M0 0H{W}V{H}H0Z", False)]
    outlines, count = [], 0
    row = 0
    y = 70
    while y < H - 50:
        offset = 0 if row % 2 == 0 else w / 2
        x = 50 + offset
        while x < W - 40:
            hexagon = [(x + r * math.cos(math.radians(60 * i - 30)), y + r * math.sin(math.radians(60 * i - 30))) for i in range(6)]
            if all(20 <= px <= W - 20 and 20 <= py <= H - 20 for px, py in hexagon):
                count += 1
                regions.append((f"cell{count}", d(hexagon), False))
                outlines.append(d(hexagon))
            x += w
        y += r * 1.5
        row += 1
    return page(W, H, regions, outlines), count


# MARK: Hearts: rows of hearts, every other row shifted.

def hearts():
    W, H = 600, 700
    regions = [("bg", f"M0 0H{W}V{H}H0Z", False)]
    outlines, count = [], 0

    def heart(cx, cy, s):
        points = []
        for i in range(72):
            t = 2 * math.pi * i / 72
            x = 16 * math.sin(t) ** 3
            y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
            points.append((cx + x * s, cy + y * s))
        return points

    for row in range(5):
        cols = 4 if row % 2 == 0 else 3
        for col in range(cols):
            cx = 90 + col * 140 + (0 if row % 2 == 0 else 70)
            cy = 95 + row * 128
            shape = heart(cx, cy, 3.4)
            count += 1
            regions.append((f"heart{count}", d(shape), False))
            outlines.append(d(shape))
    return page(W, H, regions, outlines), count


for name, (svg, count) in [("honeycomb", honeycomb()), ("heartspattern", hearts())]:
    open(f"{OUT}/{name}.svg", "w").write(svg)
    print(name, count, "parts")
