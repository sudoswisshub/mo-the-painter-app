"""Writes the winter holiday pages: a Christmas tree with ornaments and presents, and a gingerbread friend.

Run from the repository root:
    python3 Tools/ColoringPages/winter.py ColorBuddySwift/ColoringPages
"""
import math, sys

OUT = sys.argv[1]


def d(points, close=True):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points) + ("Z" if close else "")


def page(width, height, regions, lines):
    body = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}">',
            f'<rect x="0" y="0" width="{width}" height="{height}" fill="#ffffff"/>']
    body += [f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{d(points)}"/>' for name, points in regions]
    body.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
    body += [f'<path d="{d(points, close)}"/>' for points, close in lines]
    body += ['</g>', '</svg>']
    return "\n".join(body) + "\n"


def circle(cx, cy, r, n=40):
    return [(cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def star(cx, cy, r, inner=0.45):
    return [(cx + (r if i % 2 == 0 else r * inner) * math.cos(-math.pi / 2 + math.pi * i / 5),
             cy + (r if i % 2 == 0 else r * inner) * math.sin(-math.pi / 2 + math.pi * i / 5)) for i in range(10)]


def rect(x, y, w, h):
    return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]


def tree():
    W, H = 600, 700
    cx = 300
    # Three tiers that share their edges, so no outline runs across another part: each tier's top
    # is the scalloped hem of the one above it.
    tiers = [(150, 290, 120), (290, 420, 175), (420, 560, 230)]  # top y, bottom y, half width at the bottom

    def hem(bottom, half):
        return [(cx + half - 2 * half * i / 24, bottom + 9 * math.sin(i / 24 * 6 * math.pi)) for i in range(25)]

    regions, lines = [("bg", rect(0, 0, W, H)), ("floor", rect(0, 640, W, H - 640))], [([(0, 640), (W, 640)], False)]
    above = None
    for index, (top, bottom, half) in enumerate(tiers):
        lower = hem(bottom, half)  # right to left
        if above is None:
            shape = [(cx, top)] + lower
        else:
            # Down the right side from the upper hem's right end, along this hem (right to left),
            # up the left side, then back along the upper hem from left to right.
            shape = [above[0]] + lower + [above[-1]] + above[::-1][1:-1]
        regions.append((f"tier{index + 1}", shape))
        lines.append((shape, True))
        above = lower
    trunk = rect(cx - 38, 572, 76, 68)
    regions.append(("trunk", trunk))
    lines.append(([(cx - 38, 572), (cx - 38, 640)], False))
    lines.append(([(cx + 38, 572), (cx + 38, 640)], False))
    ornaments = [(255, 255, 15), (340, 240, 14), (215, 375, 17), (300, 345, 16), (385, 380, 17),
                 (170, 510, 18), (265, 485, 17), (350, 520, 18), (440, 500, 17)]
    for index, (x, y, r) in enumerate(ornaments):
        ball = circle(x, y, r)
        regions.append((f"ornament{index + 1}", ball))
        lines.append((ball, True))
    topper = star(cx, 100, 46)
    regions.append(("star", topper))
    lines.append((topper, True))
    # Two presents on the floor, beside the trunk, each with a ribbon down the middle.
    for index, (x, w, h) in enumerate([(105, 115, 62), (390, 100, 60)]):
        y = 640 - h
        box = rect(x, y, w, h)
        ribbon = rect(x + w / 2 - 10, y, 20, h)
        regions += [(f"present{index + 1}", box), (f"ribbon{index + 1}", ribbon)]
        lines += [(box, True), (ribbon, True)]
    return page(W, H, regions, lines)


def gingerbread():
    W, H = 600, 700
    cx = 300
    # One outline: a round head, arms out, legs apart, built from circles joined by straight sides.
    hx, hy, hr = cx, 175, 92
    head = circle(hx, hy, hr, 60)
    attach = math.asin(60 / hr)  # where the neck meets the head, either side of straight down
    # The head's lower arc, from the right attach point round to the left one (y grows downward).
    neck = [(hx + hr * math.sin(a), hy + hr * math.cos(a)) for a in [attach - 2 * attach * i / 12 for i in range(13)]]
    body = [(cx - 60, hy + hr * math.cos(attach)), (cx - 90, 268), (cx - 215, 300), (cx - 230, 360), (cx - 200, 395), (cx - 95, 370),
            (cx - 100, 470), (cx - 175, 590), (cx - 165, 640), (cx - 110, 650), (cx - 20, 540),
            (cx + 20, 540), (cx + 110, 650), (cx + 165, 640), (cx + 175, 590), (cx + 100, 470),
            (cx + 95, 370), (cx + 200, 395), (cx + 230, 360), (cx + 215, 300), (cx + 90, 268),
            (cx + 60, hy + hr * math.cos(attach))] + neck[1:-1]
    regions = [("bg", rect(0, 0, W, H)), ("body", body), ("head", head)]
    # The body's outline leaves out the neck arc, which the head's own outline draws.
    lines = [(body[:-(len(neck) - 2)], False), (head, True)]
    eyes = [circle(cx - 35, 155, 14), circle(cx + 35, 155, 14)]
    smile = [(cx - 45 + 90 * i / 20, 215 + 22 * math.sin(math.pi * i / 20)) for i in range(21)]
    buttons = [circle(cx, 330 + 55 * i, 18) for i in range(3)]
    cheeks = [circle(cx - 60, 200, 13), circle(cx + 60, 200, 13)]
    # Icing zigzags on the arms and legs.
    def zigzag(x0, y0, x1, y1, n=6, amp=10):
        return [(x0 + (x1 - x0) * i / n + (amp if i % 2 else -amp) * (y1 - y0) / max(1, math.hypot(x1 - x0, y1 - y0)),
                 y0 + (y1 - y0) * i / n - (amp if i % 2 else -amp) * (x1 - x0) / max(1, math.hypot(x1 - x0, y1 - y0))) for i in range(n + 1)]
    icing = [zigzag(cx - 205, 320, cx - 200, 380, 4), zigzag(cx + 205, 320, cx + 200, 380, 4),
             zigzag(cx - 165, 600, cx - 115, 625, 4), zigzag(cx + 165, 600, cx + 115, 625, 4)]
    bow = [(cx - 45, 278), (cx - 45, 312), (cx, 295), (cx + 45, 312), (cx + 45, 278), (cx, 295)]
    regions += [(f"eye{i + 1}", e) for i, e in enumerate(eyes)]
    regions += [(f"button{i + 1}", b) for i, b in enumerate(buttons)]
    regions += [(f"cheek{i + 1}", c) for i, c in enumerate(cheeks)]
    regions.append(("bow", bow))
    lines += [(e, True) for e in eyes] + [(smile, False)] + [(b, True) for b in buttons] + [(c, True) for c in cheeks]
    lines += [(z, False) for z in icing] + [(bow, True)]
    return page(W, H, regions, lines)


for name, svg in [("christmastree", tree()), ("gingerbread", gingerbread())]:
    open(f"{OUT}/{name}.svg", "w").write(svg)
    print(name)
