"""Writes the Draw group's scene pages (meadow, sea, space): a few big parts to fill and lots of room to draw.

Run from the repository root:
    python3 Tools/ColoringPages/scenes.py ColorBuddySwift/ColoringPages
"""
import math, sys
out = sys.argv[1]
W, H = 800, 600

def d(points, close=True):
    s = "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in points)
    return s + ("Z" if close else "")

def circle(cx, cy, r, n=48):
    return [(cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n)) for i in range(n)]

def ellipse(cx, cy, rx, ry, a0=0, a1=2 * math.pi, n=48):
    return [(cx + rx * math.cos(a0 + (a1 - a0) * i / n), cy + ry * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]

def star(cx, cy, r, inner=0.45, n=5):
    pts = []
    for i in range(n * 2):
        rr = r if i % 2 == 0 else r * inner
        a = -math.pi / 2 + math.pi * i / n
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return pts

def cloud(cx, cy, w):
    # A flat bottom under the outline of three overlapping round bumps.
    bumps = [(cx - w * 0.26, w * 0.2), (cx, w * 0.27), (cx + w * 0.26, w * 0.2)]
    base = cy + w * 0.08
    left, right = cx - w * 0.46, cx + w * 0.46
    pts = [(left, base)]
    n = 60
    for i in range(n + 1):
        x = left + (right - left) * i / n
        tops = [base - (r * r - (x - bx) ** 2) ** 0.5 * 0.85 for bx, r in bumps if abs(x - bx) <= r]
        pts.append((x, min(tops) if tops else base))
    pts.append((right, base))
    return pts

def wave(y0, amp, periods, phase=0, n=80):
    return [(W * i / n, y0 + amp * math.sin(2 * math.pi * periods * i / n + phase)) for i in range(n + 1)]

def svg(regions, lines, frame=True):
    body = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
            f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
    for name, pts in regions:
        body.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{d(pts)}"/>')
    body.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
    for pts, close in lines:
        body.append(f'<path d="{d(pts, close)}"/>')
    body.append('</g>')
    if frame:
        body.append(f'<rect x="3" y="3" width="{W - 6}" height="{H - 6}" rx="18" fill="none" stroke="#c9c9d6" stroke-width="6"/>')
    body.append('</svg>')
    return "\n".join(body) + "\n"

full = [(0, 0), (W, 0), (W, H), (0, H)]
below = lambda curve: curve + [(W, H), (0, H)]

# Meadow: sky, sun, two clouds, a far hill and the grass in front.
hill = wave(410, 45, 0.8, 0.6)
grass = wave(490, 14, 1.6, 2.0)
sun = circle(680, 110, 55)
c1, c2 = cloud(210, 120, 210), cloud(470, 190, 150)
meadow = svg(
    [("sky", full), ("sun", sun), ("cloud1", c1), ("cloud2", c2), ("hill", below(hill)), ("grass", below(grass))],
    [(sun, True), (c1, True), (c2, True), (hill, False), (grass, False)],
)

# Under the sea: water, sandy floor, two rocks, two seaweeds and a few bubbles.
sand = wave(500, 12, 1.2, 1.0)
rock1 = ellipse(150, 515, 85, 60, math.pi, 2 * math.pi)
rock2 = ellipse(660, 512, 65, 45, math.pi, 2 * math.pi)
def weed(x0, top):
    # A wavy ribbon growing out of the sand.
    base = 500 + 12 * math.sin(2 * math.pi * 1.2 * x0 / W + 1.0) + 4
    steps = 16
    sway = lambda i: 22 * math.sin(i / 2.2) * i / steps
    left = [(x0 - 13 + sway(i), base - (base - top) * i / steps) for i in range(steps + 1)]
    right = [(x0 + 13 + sway(i), base - (base - top) * i / steps) for i in range(steps + 1)]
    return left + right[::-1]
w1, w2 = weed(330, 330), weed(470, 380)
bubbles = [circle(120, 155, 24, 32), circle(165, 98, 18, 32), circle(140, 48, 14, 32)]
sea = svg(
    [("water", full), ("weed1", w1), ("weed2", w2), ("sand", below(sand)), ("rock1", rock1), ("rock2", rock2)]
    + [(f"bubble{i + 1}", b) for i, b in enumerate(bubbles)],
    [(sand, False), (rock1, True), (rock2, True), (w1, True), (w2, True)] + [(b, True) for b in bubbles],
)

# Outer space: the dark, a big planet with two craters, a moon and a few stars.
planet = circle(170, 470, 130, 64)
craters = [circle(130, 430, 26, 32), circle(215, 505, 18, 32)]
moon = circle(660, 140, 50)
stars = [star(420, 95, 34), star(565, 300, 30), star(320, 235, 28), star(715, 455, 32), star(95, 120, 28)]
space = svg(
    [("space", full), ("planet", planet)] + [(f"crater{i + 1}", c) for i, c in enumerate(craters)]
    + [("moon", moon)] + [(f"star{i + 1}", s) for i, s in enumerate(stars)],
    [(planet, True)] + [(c, True) for c in craters] + [(moon, True)] + [(s, True) for s in stars],
)

for name, text in [("meadow", meadow), ("sea", sea), ("space", space)]:
    open(f"{out}/{name}.svg", "w").write(text)
print("ok")


# MARK: More scenes: a city skyline and a farm.

def rect(x, y, w, h):
    return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]


def city():
    regions, lines = [("sky", full)], []
    moon = circle(690, 90, 38)
    regions.append(("moon", moon))
    lines.append((moon, True))
    # Buildings side by side along the street, each with a grid of windows.
    buildings = [(30, 250, 120), (150, 170, 110), (260, 300, 100), (360, 130, 130), (490, 230, 110), (600, 190, 170)]
    street_y = 520
    for index, (x, top, width) in enumerate(buildings):
        body = rect(x, top, width, street_y - top)
        regions.append((f"building{index + 1}", body))
        lines.append((body, True))
        # Few, big windows: each one is a part small fingers can tap.
        cols = max(2, int(width // 55))
        rows = max(2, int((street_y - top - 40) // 75))
        gap_x = width / cols
        for row in range(rows):
            for col in range(cols):
                wx = x + gap_x * col + gap_x * 0.18
                wy = top + 22 + row * 75
                if wy + 46 > street_y - 16:
                    continue
                window = rect(wx, wy, gap_x * 0.64, 46)
                regions.append((f"window{index + 1}_{row + 1}_{col + 1}", window))
                lines.append((window, True))
    road = rect(0, street_y, W, H - street_y)
    regions.insert(1, ("road", road))
    lines.append(([(0, street_y), (W, street_y)], False))
    # Dashed road markings.
    for x in range(40, W, 150):
        mark = rect(x, 550, 80, 22)
        regions.append((f"mark{x}", mark))
        lines.append((mark, True))
    return svg(regions, lines)


def farm():
    hill_back = wave(330, 40, 0.7, 0.4)
    hill_front = wave(420, 20, 1.1, 1.8)
    sun = circle(110, 100, 50)
    barn_left, barn_right = 425, 655

    # A hill's line stops at the barn's sides, so it never runs across the barn.
    def outside_barn(curve):
        left = [p for p in curve if p[0] <= barn_left]
        right = [p for p in curve if p[0] >= barn_right]
        return [(part, False) for part in (left, right) if len(part) > 1]

    regions = [("sky", full), ("sun", sun), ("hill", below(hill_back)), ("field", below(hill_front))]
    lines = [(sun, True)] + outside_barn(hill_back) + outside_barn(hill_front)
    # The barn: walls, a roof, a big door with a cross, and a hayloft window.
    barn = [(440, 470), (440, 300), (540, 230), (640, 300), (640, 470)]
    roof = [(425, 305), (540, 215), (655, 305), (640, 318), (540, 240), (440, 318)]
    door = rect(500, 380, 80, 90)
    loft = rect(520, 280, 40, 40)
    regions += [("barn", barn), ("roof", roof), ("door", door), ("loft", loft)]
    lines += [(barn, True), (roof, True), (door, True), (loft, True),
              ([(500, 380), (580, 470)], False), ([(580, 380), (500, 470)], False)]
    # A fence: pointed posts, with rail pieces only between them so no lines cross.
    posts = list(range(30, 400, 80))
    for i, x in enumerate(posts):
        post = [(x, 545), (x, 465), (x + 12, 452), (x + 24, 465), (x + 24, 545)]
        regions.append((f"post{i + 1}", post))
        lines.append((post, True))
        if i + 1 < len(posts):
            for j, y in enumerate([472, 506]):
                rail = rect(x + 24, y, posts[i + 1] - x - 24, 22)
                regions.append((f"rail{i + 1}_{j + 1}", rail))
                lines.append((rail, True))
    # Two puffy clouds.
    c1, c2 = cloud(330, 110, 170), cloud(560, 80, 130)
    regions += [("cloud1", c1), ("cloud2", c2)]
    lines += [(c1, True), (c2, True)]
    return svg(regions, lines)


for name, text in [("city", city()), ("farm", farm())]:
    open(f"{out}/{name}.svg", "w").write(text)
print("ok")
