"""Writes the Santa Edition pages. Shapes are listed back to front; an outline hidden by a later shape is
cut away, so no line crosses a part in front of it.

Run from the repository root:
    Tools/.venv/bin/python -P Tools/ColoringPages/santa_edition.py ColorBuddySwift/ColoringPages
(-P because numbers.py in this folder would otherwise stand in for the standard module.)
"""
import math, sys
import cv2
import numpy as np

OUT = sys.argv[1]
W, H = 600, 700


def ell(cx, cy, rx, ry=None, a0=0, a1=360, rot=0):
    ry = ry or rx
    c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    pts = []
    for i in range(73):
        t = math.radians(a0 + (a1 - a0) * i / 72)
        x, y = rx * math.cos(t), ry * math.sin(t)
        pts.append((cx + x * c - y * s, cy + x * s + y * c))
    return pts


def rect(x, y, w, h):
    return [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]


def smooth(pts, close=True, n=14):
    """A curve through the points (Catmull-Rom)."""
    out, k = [], len(pts)
    at = (lambda i: pts[i % k]) if close else (lambda i: pts[min(max(i, 0), k - 1)])
    for i in range(k if close else k - 1):
        p0, p1, p2, p3 = (at(i + j) for j in (-1, 0, 1, 2))
        for s in range(n):
            t = s / n
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t
                                    + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(p0, p1, p2, p3)))
    if not close:
        out.append(pts[-1])
    return out


def band(center, half):
    """A closed strip around a line of points."""
    left, right = [], []
    for i, (x, y) in enumerate(center):
        a, b = center[max(0, i - 1)], center[min(len(center) - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        l = math.hypot(dx, dy) or 1
        left.append((x - dy / l * half, y + dx / l * half))
        right.append((x + dy / l * half, y - dx / l * half))
    return left + right[::-1]


def flip(pts):
    return [(W - x, y) for x, y in pts]


def star(cx, cy, r):
    return [(cx + (r if i % 2 == 0 else r * .45) * math.sin(math.pi * i / 5),
             cy - (r if i % 2 == 0 else r * .45) * math.cos(math.pi * i / 5)) for i in range(10)]


def d(pts, close):
    return "M" + "L".join(f"{x:.1f} {y:.1f}" for x, y in pts) + ("Z" if close else "")


def page(items):
    """items: (region name, points), or (None, points) for a line on top of what came before it."""
    items = [("bg", rect(0, 0, W, H))] + items
    body = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
            f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
    body += [f'<path data-region="{n}" fill="#ffffff" stroke="none" d="{d(p, True)}"/>' for n, p in items if n]
    body.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
    for i, (name, pts) in enumerate(items):
        if name == "bg":
            continue
        covers = [np.array(p, np.float32).reshape(-1, 1, 2) for n, p in items[i + 1:] if n]
        path = pts + [pts[0]] if name else pts
        dense = []
        for a, b in zip(path, path[1:]):
            n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / 2))
            dense += [(a[0] + (b[0] - a[0]) * s / n, a[1] + (b[1] - a[1]) * s / n) for s in range(n)]
        dense.append(path[-1])
        run = []
        for p in dense + [None]:
            hidden = p is None or any(cv2.pointPolygonTest(c, p, True) > 0.5 for c in covers)
            if hidden:
                if len(run) > 1:
                    body.append(f'<path d="{d(run[::2] + ([run[-1]] if len(run) % 2 == 0 else []), False)}"/>')
                run = []
            else:
                run.append(p)
    return "\n".join(body + ['</g>', '</svg>']) + "\n"


def face(cx, cy, s=1.0):
    return [("eyeL", ell(cx - 40 * s, cy, 10 * s, 14 * s)), ("eyeR", ell(cx + 40 * s, cy, 10 * s, 14 * s))]


def santa():
    beard = smooth([(150, 380), (125, 470), (165, 560), (215, 585), (255, 640), (300, 665), (345, 640), (385, 585),
                    (435, 560), (475, 470), (450, 380), (300, 340)])
    hat = smooth([(155, 270), (190, 150), (280, 65), (400, 60), (490, 130), (530, 240), (490, 255), (430, 285), (300, 290)])
    half = smooth([(300, 448), (250, 425), (195, 440), (160, 485), (215, 505), (270, 490), (300, 466)])
    return page([("beard", beard), ("hat", hat), ("face", ell(300, 360, 140, 120)),
                 ("cheekL", ell(215, 398, 24)), ("cheekR", ell(385, 398, 24)), *face(300, 355, 1.1),
                 ("beardFront", smooth([(165, 400), (215, 425), (300, 435), (385, 425), (435, 400), (440, 480), (385, 560), (300, 600), (215, 560), (160, 480)])),
                 ("mouth", ell(300, 512, 34, 26)), ("moustacheL", half), ("moustacheR", flip(half)),
                 ("nose", ell(300, 425, 30, 26)),
                 ("brim", smooth([(135, 250), (220, 228), (300, 222), (380, 228), (465, 250), (478, 290), (455, 318), (380, 300), (300, 294), (220, 300), (145, 318), (122, 290)])),
                 ("pompom", ell(510, 250, 42))])


def reindeer():
    antler = band(smooth([(235, 215), (205, 150), (150, 110), (105, 45)], False), 14)
    tine1 = band(smooth([(200, 150), (205, 100), (215, 55)], False), 13)
    tine2 = band(smooth([(150, 112), (110, 120), (65, 110)], False), 13)
    ear = smooth([(190, 270), (120, 225), (70, 250), (100, 305), (185, 320)])
    inner = smooth([(165, 280), (125, 252), (98, 262), (120, 288), (165, 298)])
    items = []
    for side, f in (("L", lambda p: p), ("R", flip)):
        items += [(f"tineA{side}", f(tine1)), (f"tineB{side}", f(tine2)), (f"antler{side}", f(antler)),
                  (f"ear{side}", f(ear)), (f"earInner{side}", f(inner))]
    items += [("neck", smooth([(215, 480), (385, 480), (420, 600), (430, 720), (170, 720), (180, 600)])),
              ("head", smooth([(300, 190), (390, 215), (425, 300), (400, 400), (385, 500), (300, 550), (215, 500), (200, 400), (175, 300), (210, 215)])),
              ("muzzle", ell(300, 460, 108, 92)), *face(300, 320, 1.25), ("nose", ell(300, 420, 50, 42)),
              (None, ell(300, 440, 55, 65, 30, 150)),
              ("collar", smooth([(195, 575), (300, 605), (405, 575), (418, 615), (300, 650), (182, 615)])),
              ("bell", ell(300, 652, 34))]
    return page(items)


def elf():
    ear = smooth([(190, 290), (110, 235), (60, 225), (95, 310), (185, 360)])
    sleeve = smooth([(225, 470), (150, 490), (90, 560), (120, 600), (180, 575), (235, 550)])
    hand = ell(98, 585, 30)
    leg, shoe = rect(232, 600, 46, 60), smooth([(220, 640), (280, 640), (284, 678), (220, 682), (150, 680), (140, 640), (172, 655)])
    items = []
    for side, f in (("L", lambda p: p), ("R", flip)):
        items += [(f"leg{side}", f(leg)), (f"shoe{side}", f(shoe)), (f"hand{side}", f(hand)), (f"sleeve{side}", f(sleeve)), (f"ear{side}", f(ear))]
    tunic = [(230, 440), (370, 440), (415, 620), (377, 598), (338, 628), (300, 598), (262, 628), (223, 598), (185, 620)]
    collar = [(205, 425), (395, 425), (405, 480), (355, 458), (330, 500), (300, 460), (270, 500), (245, 458), (195, 480)]
    items += [("tunic", tunic), ("belt", [(209, 530), (391, 530), (401, 568), (199, 568)]), ("buckle", rect(276, 526, 48, 46)),
              ("collar", collar), ("face", ell(300, 330, 125, 120)), ("cheekL", ell(222, 365, 21)), ("cheekR", ell(378, 365, 21)),
              *face(300, 320), ("nose", ell(300, 355, 14)), (None, ell(300, 360, 60, 45, 35, 145)),
              ("hat", smooth([(175, 260), (215, 160), (290, 80), (400, 55), (490, 100), (425, 125), (425, 235), (410, 255), (300, 255)])),
              ("brim", [(160, 235), (440, 235), (445, 285), (405, 265), (370, 300), (335, 265), (300, 300), (265, 265), (230, 300), (195, 265), (155, 285)]),
              ("hatBell", ell(497, 108, 28))]
    return page(items)


def candycane():
    def line(t):  # up the stem, then round the hook
        stem, arc = 400, math.pi * 115
        s = t * (stem + arc + 40)
        if s < stem:
            return (400, 650 - s)
        s -= stem
        if s < arc:
            return (285 + 115 * math.cos(s / 115), 250 - 115 * math.sin(s / 115))
        return (170, 250 + s - arc)
    n = 11
    items = []
    for i in range(n):
        items.append((f"stripe{i + 1}", band([line((i + s / 12) / n) for s in range(13)], 42)))
    bow = smooth([(400, 440), (330, 375), (265, 385), (255, 450), (290, 500), (345, 490)])
    items += [("ribbonL", [(385, 450), (420, 470), (360, 600), (335, 565), (295, 575)]),
              ("ribbonR", [(415, 450), (380, 470), (440, 600), (465, 565), (505, 575)]),
              ("bowL", bow), ("bowR", [(800 - x, y) for x, y in bow]), ("knot", ell(400, 442, 34, 30))]
    items += [("starA", star(110, 520, 50)), ("starB", star(500, 120, 55)), ("starC", star(90, 110, 42))]
    return page(items)


def bells():
    def bell(cx, cy, rot):
        c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
        t = lambda pts: [(cx + x * c - y * s, cy + x * s + y * c) for x, y in pts]
        return (t(ell(0, 290, 36)), t(smooth([(-40, 10), (0, -5), (40, 10), (80, 70), (80, 160), (104, 240), (0, 255), (-104, 240), (-80, 160), (-80, 70)])),
                t(smooth([(-108, 222), (0, 238), (108, 222), (118, 250), (108, 275), (0, 290), (-108, 275), (-118, 250)])),
                t([(-78, 150), (78, 150), (84, 182), (-84, 182)]))
    items = []
    for side, (c, b, r, st) in (("L", bell(235, 190, 20)), ("R", bell(365, 190, -20))):
        items += [(f"clapper{side}", c), (f"bell{side}", b), (f"stripe{side}", st), (f"rim{side}", r)]
    bow = smooth([(300, 190), (230, 90), (140, 70), (95, 140), (130, 225), (220, 225)])
    leaf = smooth([(285, 120), (235, 100), (215, 55), (245, 30), (290, 60)])
    items += [("bowL", bow), ("bowR", flip(bow)), ("leafL", leaf), ("leafR", flip(leaf)), ("knot", ell(300, 185, 48, 42)),
              ("berryA", ell(270, 120, 20)), ("berryB", ell(330, 120, 20)), ("berryC", ell(300, 95, 20))]
    return page(items)


def workshop():
    snow = [(60, 345)] + [(x, y) for i in range(6) for x, y in ell(100 + 80 * i, 345, 40, 34, 180, 0)]
    roof = [(300, 90), (545, 350), (55, 350)]
    items = [("snowHill", smooth([(-40, 590), (150, 560), (300, 575), (450, 560), (640, 590), (640, 740), (-40, 740)])),
             ("chimney", rect(415, 120, 70, 185)), ("chimneySnow", smooth([(400, 110), (450, 95), (500, 110), (500, 140), (450, 148), (400, 140)])),
             ("house", rect(100, 340, 400, 260)), ("roof", roof), ("eaves", smooth([(40, 340), (170, 330), (300, 335), (430, 330), (560, 340), (560, 372), (510, 388), (440, 366), (370, 390), (300, 366), (230, 390), (160, 366), (90, 388), (40, 372)])),
             ("roundWindow", ell(300, 250, 48)), ("starWindow", star(300, 252, 38)),
             ("door", rect(245, 430, 110, 170)), ("wreath", ell(300, 480, 36)), ("wreathHole", ell(300, 480, 16)), ("knob", ell(338, 535, 8)),
             ("step", rect(225, 596, 150, 28))]
    for n, x in (("L", 130), ("R", 390)):
        items += [(f"pane{n}{i}", rect(x + 40 * (i % 2), 440 + 45 * (i // 2), 40, 45)) for i in range(4)]
        items += [(f"sill{n}", rect(x - 10, 530, 100, 20))]
    items += [("giftA", rect(60, 590, 90, 75)), ("giftARibbon", rect(95, 590, 20, 75)),
              ("giftB", rect(455, 580, 80, 90)), ("giftBRibbon", rect(485, 580, 20, 90))]
    items += [(f"flake{i}", star(x, y, 24)) for i, (x, y) in enumerate([(80, 110), (170, 60), (530, 60), (65, 240)])]
    return page(items)


def cookies():
    items = [("table", rect(-20, 560, W + 40, 160)), ("plate", ell(225, 575, 195, 62)), ("plateInner", ell(225, 565, 145, 38))]
    for n, (x, y, r) in enumerate([(160, 520, 70), (285, 525, 70), (220, 430, 74)]):
        items.append((f"cookie{n}", ell(x, y, r)))
        items += [(f"chip{n}{k}", ell(x + dx * r, y + dy * r, 10)) for k, (dx, dy) in enumerate([(-.45, -.35), (.35, -.45), (0, .05), (.5, .25)])]
    items += [("glass", [(390, 260), (550, 260), (530, 600), (410, 600)]), ("milk", [(396, 345), (544, 345), (530, 600), (410, 600)]),
              ("milkTop", ell(470, 345, 74, 20)), ("rim", ell(470, 260, 80, 22)),
              ("note", [(70, 90), (330, 60), (350, 300), (90, 330)])]
    items += [(None, [(115, 220 + 35 * i), (300 - 50 * (i == 2), 199 + 35 * i + 6 * (i == 2))]) for i in range(3)]
    items += [("noteHeart", smooth([(205, 185), (160, 145), (155, 115), (180, 100), (203, 122), (225, 95), (252, 108), (248, 140)]))]
    return page(items)


for name, make in [("santaclaus", santa), ("reindeer", reindeer), ("elf", elf), ("candycane", candycane),
                   ("jinglebells", bells), ("santaworkshop", workshop), ("santacookies", cookies)]:
    with open(f"{OUT}/{name}.svg", "w") as f:
        f.write(make())
    print(name)
