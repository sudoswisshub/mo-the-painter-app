"""Writes the snowman page: a striped scarf, a top hat, a carrot nose, a little cardinal, pines and snowflakes.

Every shape is a colourable region drawn bottom to top. Outlines are clipped wherever a later shape covers
them, so no line runs across another part.

Run from the repository root:
    python3 Tools/ColoringPages/snowman.py ColorBuddySwift/ColoringPages
"""
import math, sys

OUT = sys.argv[1]
W, H = 600, 700
CX = 300
STROKE = 9


def circle(cx, cy, r, n=96):
    return [(cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def ellipse(cx, cy, rx, ry, angle=0, n=64):
    c, s = math.cos(angle), math.sin(angle)
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        x, y = rx * math.cos(a), ry * math.sin(a)
        pts.append((cx + x * c - y * s, cy + x * s + y * c))
    return pts


def rect(x, y, w, h):
    return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]


def rounded(x, y, w, h, r, n=8):
    pts = []
    for cx, cy, a0 in [(x + w - r, y + r, -90), (x + w - r, y + h - r, 0), (x + r, y + h - r, 90), (x + r, y + r, 180)]:
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def inside(pt, poly):
    x, y = pt
    hit = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            hit = not hit
        j = i
    return hit


def densify(pts, closed, step=2.0):
    out = []
    n = len(pts)
    for i in range(n if closed else n - 1):
        a, b = pts[i], pts[(i + 1) % n]
        k = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / step))
        out += [lerp(a, b, j / k) for j in range(k)]
    if not closed:
        out.append(pts[-1])
    return out


def bbox(poly):
    xs, ys = [p[0] for p in poly], [p[1] for p in poly]
    return min(xs), min(ys), max(xs), max(ys)


items = []  # (name or None, polygon or None, outlines [(points, closed)]) bottom to top


def shape(name, poly, outline=None, closed=True):
    items.append((name, poly, [(poly, True)] if outline is None else outline))


def lines(*strokes):
    items.append((None, None, [(s, False) for s in strokes]))


# ---- Sky and pines -------------------------------------------------------------------------------
shape("sky", rect(0, 0, W, H), [])


def pine(x, base, width, height):
    tiers = 3
    for t in range(tiers):
        bottom = base - t * height * 0.27
        top = base - height * (0.5 + t * 0.27) if t < tiers - 1 else base - height
        half = width / 2 * (1 - t * 0.27)
        lip = 1.0
        shape(f"pine{x}tier{t + 1}", [(x, top), (x + half * lip, bottom), (x - half * lip, bottom)])


pine(68, 600, 112, 175)
pine(534, 600, 104, 165)

# ---- Snowy ground ---------------------------------------------------------------------------------
ground_top = [(x, 598 - 12 * math.sin(math.pi * x / W) + 5 * math.sin(x / 45)) for x in range(0, W + 1, 10)]
ground = ground_top + [(W, H), (0, H)]
shape("snow", ground, [(ground_top, False)])
shape("snowball1", circle(150, 650, 26))
shape("snowball2", circle(462, 664, 20))
lines([(40 + i * 3, 660 - 9 * math.sin(math.pi * i / 22)) for i in range(23)],
      [(380 + i * 3, 632 - 8 * math.sin(math.pi * i / 22)) for i in range(23)],
      [(232 + i * 3, 686 - 8 * math.sin(math.pi * i / 22)) for i in range(23)])

# ---- Body -------------------------------------------------------------------------------------------
shape("bottom", circle(CX, 488, 122))
shape("middle", circle(CX, 328, 92))
shape("head", circle(CX, 176, 72))

# Stick arms: a main branch with two twigs each. Drawn as lines so they read as sticks.
lines([(214, 292), (176, 270), (128, 238)], [(176, 270), (148, 280), (122, 275)], [(150, 252), (140, 222)],
      [(128, 238), (104, 228)], [(128, 238), (112, 252)])
lines([(386, 292), (424, 270), (472, 238)], [(424, 270), (452, 280), (478, 275)], [(450, 252), (460, 222)])

# ---- Scarf: tail first, then the band that wraps over the neck ------------------------------------
band_top = [(x, 232 + 11 * (1 - ((x - CX) / 82) ** 2)) for x in range(218, 383, 6)]
band_bottom = [(x, y + 36) for x, y in band_top]
band_bottom_y = lambda x: 232 + 11 * (1 - ((x - CX) / 82) ** 2) + 36
tail_left = [(330, band_bottom_y(330) - 6), (344, 376)]
tail_right = [(380, band_bottom_y(380) - 6), (398, 368)]
for i, (t0, t1) in enumerate([(0, 0.36), (0.36, 0.68), (0.68, 1)]):
    quad = [lerp(tail_left[0], tail_left[1], t0), lerp(tail_right[0], tail_right[1], t0),
            lerp(tail_right[0], tail_right[1], t1), lerp(tail_left[0], tail_left[1], t1)]
    if i == 2:  # a fringe along the hem
        left, right = quad[3], quad[2]
        hem = [lerp(right, left, k / 6) for k in range(7)]
        hem = [(x, y + (8 if k % 2 else 0)) for k, (x, y) in enumerate(hem)]
        quad = quad[:2] + hem
    shape(f"scarftail{i + 1}", quad)
shape("scarf", band_top + band_bottom[::-1])

# ---- Face ----------------------------------------------------------------------------------------------
shape("cheek1", circle(246, 190, 14))
shape("cheek2", circle(354, 190, 14))
nose = [(287, 168), (313, 168), (304, 208), (296, 208)]
shape("nose", nose)

# ---- Buttons ----------------------------------------------------------------------------------------
for i, y in enumerate([300, 338, 376]):
    shape(f"button{i + 1}", circle(CX, y, 12))

# ---- Top hat -------------------------------------------------------------------------------------------
shape("hat", rounded(252, 22, 96, 86, 7))
shape("hatband", rect(252, 64, 96, 36))
shape("brim", rounded(218, 98, 164, 24, 10))

# ---- A little cardinal on the right hand ------------------------------------------------------------
shape("birdtail", [(452, 214), (424, 232), (432, 240), (460, 224)])
shape("bird", ellipse(466, 212, 24, 19, math.radians(-15)))
shape("birdhead", circle(484, 192, 13))
shape("beak", [(494, 188), (508, 194), (494, 198)])
shape("birdwing", ellipse(461, 214, 14, 8, math.radians(-25), 32))
lines([(462, 230), (462, 240)], [(472, 230), (472, 240)])

# ---- Snow in the air -------------------------------------------------------------------------------------


def flake(cx, cy, r):
    strokes = []
    if r < 22:  # too small for side branches: just six spokes
        return [[(cx + r * math.cos(math.radians(60 * k)), cy + r * math.sin(math.radians(60 * k))),
                 (cx - r * math.cos(math.radians(60 * k)), cy - r * math.sin(math.radians(60 * k)))] for k in range(3)]
    for k in range(6):
        a = math.radians(60 * k + 90)
        tip = (cx + r * math.cos(a), cy + r * math.sin(a))
        strokes.append([(cx, cy), tip])
        mid = (cx + r * 0.6 * math.cos(a), cy + r * 0.6 * math.sin(a))
        for side in (-1, 1):
            b = a + side * math.radians(48)
            strokes.append([mid, (mid[0] + r * 0.32 * math.cos(b), mid[1] + r * 0.32 * math.sin(b))])
    return strokes


flake_strokes = []
for fx, fy, fr in [(84, 108, 26), (172, 50, 18), (440, 54, 18), (520, 112, 28), (84, 346, 25), (530, 340, 24),
                   (210, 410, 0), (110, 480, 0)]:
    if fr:
        flake_strokes += flake(fx, fy, fr)
dots = [(40, 190), (134, 176), (214, 90), (400, 98), (560, 220), (468, 152), (58, 270), (548, 420),
        (30, 420), (150, 400), (498, 400), (560, 520), (40, 520)]

# ---- Output --------------------------------------------------------------------------------------------------


def runs(points, closed, occluders):
    """The visible stretches of an outline: points not covered by a shape drawn later."""
    pts = densify(points, closed)
    keep = []
    for p in pts:
        hidden = False
        for poly, box in occluders:
            if box[0] <= p[0] <= box[2] and box[1] <= p[1] <= box[3] and inside(p, poly):
                hidden = True
                break
        keep.append(not hidden)
    if all(keep):
        return [(pts, closed)]
    if not any(keep):
        return []
    out, cur = [], []
    start = next(i for i, k in enumerate(keep) if not k) if closed else 0
    order = list(range(start, len(pts))) + list(range(start)) if closed else list(range(len(pts)))
    for i in order:
        if keep[i]:
            cur.append(pts[i])
        elif cur:
            out.append((cur, False))
            cur = []
    if cur:
        out.append((cur, False))
    return out


def path(points, closed):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + ("Z" if closed else "")


body = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
        f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
polys = [(poly, bbox(poly)) if poly else None for _, poly, _ in items]
for name, poly, _ in items:
    if name:
        body.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path(poly, True)}"/>')
body.append(f'<g fill="none" stroke="#111111" stroke-width="{STROKE}" stroke-linejoin="round" stroke-linecap="round">')
for index, (name, poly, outlines) in enumerate(items):
    covers = [p for p in polys[index + 1:] if p]
    for points, closed in outlines:
        for piece, piece_closed in runs(points, closed, covers):
            body.append(f'<path d="{path(piece, piece_closed)}"/>')
body.append('</g>')
body.append(f'<g fill="none" stroke="#111111" stroke-width="6" stroke-linejoin="round" stroke-linecap="round">')
body += [f'<path d="{path(s, False)}"/>' for s in flake_strokes]
body.append('</g>')
for x, y in dots:
    body.append(f'<circle cx="{x}" cy="{y}" r="4.5" fill="#111111"/>')
# Coal eyes and smile.
smile = [(CX - 32 + 10.67 * i, 212 + 13 * math.sin(math.pi * i / 6)) for i in range(7)]
body.append('<circle cx="274" cy="154" r="8" fill="#111111"/>')
body.append('<circle cx="326" cy="154" r="8" fill="#111111"/>')
body.append('<circle cx="490" cy="190" r="3" fill="#111111"/>')
for x, y in smile:
    body.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="4.5" fill="#111111"/>')
body.append('</svg>')
open(f"{OUT}/snowman.svg", "w").write("\n".join(body) + "\n")
print("snowman")
