"""Writes the Halloween pages: a pumpkin (no face, so children can draw their own) and a friendly ghost.

Run from the repository root:
    python3 Tools/ColoringPages/halloween.py ColorBuddySwift/ColoringPages
"""
import math, sys

OUT = sys.argv[1]


def d(points, close=True):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + ("Z" if close else "")


def page(width, height, regions, lines):
    body = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}">',
            f'<rect x="0" y="0" width="{width}" height="{height}" fill="#ffffff"/>']
    body += [f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{d(points)}"/>' for name, points in regions]
    body.append('<g fill="none" stroke="#111111" stroke-width="8" stroke-linejoin="round" stroke-linecap="round">')
    body += [f'<path d="{d(points, close)}"/>' for points, close in lines]
    body += ['</g>', '</svg>']
    return "\n".join(body) + "\n"


def ellipse(cx, cy, rx, ry, n=64):
    return [(cx + rx * math.cos(2 * math.pi * i / n), cy + ry * math.sin(2 * math.pi * i / n)) for i in range(n)]


def star(cx, cy, r, inner=0.45):
    return [(cx + (r if i % 2 == 0 else r * inner) * math.cos(-math.pi / 2 + math.pi * i / 5),
             cy + (r if i % 2 == 0 else r * inner) * math.sin(-math.pi / 2 + math.pi * i / 5)) for i in range(10)]


def pumpkin():
    W, H = 600, 600
    cx, cy, rx, ry = 300, 360, 240, 175
    steps = 40

    def meridian(u):
        # From the top dimple to the bottom one; u = -1 and 1 are the sides.
        points = []
        for i in range(steps + 1):
            t = math.pi * i / steps  # 0 at the top, pi at the bottom
            y = cy - ry * math.cos(t)
            x = cx + u * rx * math.sin(t)
            points.append((x, y))
        return points

    ribs = [-1, -0.62, -0.22, 0.22, 0.62, 1]
    regions, lines = [("bg", [(0, 0), (W, 0), (W, H), (0, H)])], []
    for index in range(len(ribs) - 1):
        left, right = meridian(ribs[index]), meridian(ribs[index + 1])
        regions.append((f"slice{index + 1}", left + right[::-1]))
    for u in ribs:
        lines.append((meridian(u), False))
    top = cy - ry + 18
    # The stem's base tucks into the top of the pumpkin, where the ribs meet.
    stem = [(284, top - 14), (276, top - 40), (286, top - 78), (306, top - 86), (318, top - 76), (310, top - 40), (316, top - 14)]
    leaf = [(318, top - 52), (360, top - 92), (420, top - 96), (440, top - 70), (400, top - 40), (350, top - 34)]
    vine = [(300 - 10 + 46 * math.cos(a) * (1 - a / 14), top - 60 - 46 * math.sin(a) * (1 - a / 14) - a * 2) for a in [i * 0.25 for i in range(26)]]
    vine = [(x - 70, y + 10) for x, y in vine]
    regions += [("stem", stem), ("leaf", leaf)]
    lines += [(stem, True), (leaf, True), ([(330, top - 48), (400, top - 72)], False), (vine, False)]
    return page(W, H, regions, lines)


def ghost():
    W, H = 600, 700
    cx = 300
    # A round head, straight sides and a wavy hem.
    head = [(cx + 170 * math.cos(math.pi + math.pi * i / 40), 300 + 170 * math.sin(math.pi + math.pi * i / 40)) for i in range(41)]
    right_side = [(470 + 8 * math.sin(i / 3), 300 + 230 * i / 10) for i in range(1, 11)]
    hem = [(470 - 340 * i / 60, 530 + 22 * math.sin(i / 60 * 4 * math.pi)) for i in range(61)]
    left_side = [(130 + 8 * math.sin(i / 3), 530 - 230 * i / 10) for i in range(1, 10)]
    body = head + right_side + hem + left_side
    eye1, eye2 = ellipse(245, 300, 26, 38), ellipse(355, 300, 26, 38)
    mouth = ellipse(300, 395, 34, 26)
    cheek1, cheek2 = ellipse(200, 370, 26, 15), ellipse(400, 370, 26, 15)
    moon = ellipse(500, 95, 55, 55)
    stars = [star(90, 90, 30), star(200, 60, 20), star(540, 230, 22), star(70, 600, 24), star(530, 620, 26)]
    regions = [("night", [(0, 0), (W, 0), (W, H), (0, H)]), ("moon", moon)]
    regions += [(f"star{i + 1}", s) for i, s in enumerate(stars)]
    regions += [("ghost", body), ("eye1", eye1), ("eye2", eye2), ("mouth", mouth), ("cheek1", cheek1), ("cheek2", cheek2)]
    lines = [(moon, True)] + [(s, True) for s in stars] + [(body, True), (eye1, True), (eye2, True), (mouth, True), (cheek1, True), (cheek2, True)]
    return page(W, H, regions, lines)


for name, svg in [("pumpkin", pumpkin()), ("ghost", ghost())]:
    open(f"{OUT}/{name}.svg", "w").write(svg)
    print(name)


# MARK: Easter eggs (in this file with the other holiday pages)

def easter_eggs():
    W, H = 700, 560
    regions = [("sky", [(0, 0), (W, 0), (W, H), (0, H)])]
    lines = []
    hill = [(W * i / 60, 484 + 12 * math.sin(i / 60 * 2.2 * math.pi)) for i in range(61)]
    regions.append(("grass", hill + [(W, H), (0, H)]))
    lines.append((hill, False))
    sun = ellipse(620, 80, 45, 45)
    regions.append(("sun", sun))
    lines.append((sun, True))

    def egg_x(cx, rx, ry, cy, y):
        # Half-width of an egg shape at height y: a bit narrower at the top.
        t = (y - cy) / ry
        if abs(t) >= 1:
            return 0
        squeeze = 0.82 + 0.18 * (t + 1) / 2
        return rx * math.sqrt(1 - t * t) * squeeze

    def egg_outline(cx, cy, rx, ry, n=80):
        pts = []
        for i in range(n):
            y = cy - ry + 2 * ry * i / (n - 1)
            pts.append((cx + egg_x(cx, rx, ry, cy, y), y))
        for i in range(n):
            y = cy + ry - 2 * ry * i / (n - 1)
            pts.append((cx - egg_x(cx, rx, ry, cy, y), y))
        return pts

    def band_edge(cx, rx, ry, cy, y0, style, left_to_right=True, n=40):
        """A decorated line across the egg at height y0: zigzag, wave or straight."""
        half = egg_x(cx, rx, ry, cy, y0) * 0.999
        if style == "zigzag":
            n = 12
        pts = []
        for i in range(n + 1):
            f = i / n
            x = cx - half + 2 * half * f
            if style == "zigzag":
                dy = 8 * (1 if i % 2 else -1)
            elif style == "wave":
                dy = 9 * math.sin(f * 4 * math.pi)
            else:
                dy = 0
            # Keep the edge inside the egg near its sides.
            y = y0 + dy * min(1, 4 * f, 4 * (1 - f))
            pts.append((x, y))
        return pts if left_to_right else pts[::-1]

    eggs = [(170, 330, 95, 125, ["zigzag", "wave", "zigzag"]), (360, 300, 110, 145, ["wave", "zigzag", "wave"]), (550, 340, 90, 118, ["zigzag", "zigzag", "wave"])]
    for e, (cx, cy, rx, ry, styles) in enumerate(eggs):
        outline = egg_outline(cx, cy, rx, ry)
        # Band edges, evenly down the egg; each band is the egg between two edges.
        ys = [cy - ry + 2 * ry * (k + 1) / (len(styles) + 1) for k in range(len(styles))]
        edges = [band_edge(cx, rx, ry, cy, y, st) for y, st in zip(ys, styles)]

        def side(y_from, y_to, right):
            pts = []
            for i in range(21):
                y = y_from + (y_to - y_from) * i / 20
                x = egg_x(cx, rx, ry, cy, y)
                pts.append((cx + x if right else cx - x, y))
            return pts

        bounds = [cy - ry] + ys + [cy + ry]
        for b in range(len(bounds) - 1):
            top = edges[b - 1] if b > 0 else None
            bottom = edges[b] if b < len(edges) else None
            shape = []
            if top:
                shape += top
            else:
                shape += [(cx, cy - ry)]
            shape += side(bounds[b], bounds[b + 1], True)[1:-1]
            if bottom:
                shape += bottom[::-1]
            else:
                shape += [(cx, cy + ry)]
            shape += side(bounds[b + 1], bounds[b], False)[1:-1]
            regions.append((f"egg{e + 1}_band{b + 1}", shape))
        lines.append((outline, True))
        lines += [(edge, False) for edge in edges]
        # A few dots in the middle band of each egg.
        mid = (bounds[1] + bounds[2]) / 2
        for k, dx in enumerate([-0.45, 0, 0.45]):
            half = egg_x(cx, rx, ry, cy, mid)
            dot = ellipse(cx + dx * half, mid, 12.5, 12.5, n=24)
            regions.append((f"egg{e + 1}_dot{k + 1}", dot))
            lines.append((dot, True))
    return page(W, H, regions, lines)


open(f"{OUT}/eastereggs.svg", "w").write(easter_eggs())
print("eastereggs")
