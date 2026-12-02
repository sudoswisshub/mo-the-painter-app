#!/usr/bin/env python3
"""Draws the App Store creative assets: a flat, frameless coloring-book scene with the app name.

Writes  AppStore/<lang>/header/product-page-header.png   3840 x 1646 (21:9)
        AppStore/<lang>/header/search-result.png         3840 x 2560 (3:2)
Both are PNG without alpha.

No device, no screenshot and no frame: these are artwork only. The name and tagline sit inside each asset's
art safe area (centered); the scene runs on past it and may be cropped on narrow screens.

Usage:  python3 Tools/AppStoreScreenshots/header.py [lang|all] [--check]   (--check also writes safe-area previews)
Needs:  macOS, Google Chrome, Pillow.
"""
import math
import random
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from compose import FONTS, INK, RAINBOW, ROOT, ball, cloud, flower, render, star_path  # noqa: E402

LEFT = ["#ff7dc2", "#9938f2", "#8fd3ff", "#ff7333", "#40bf66"]
RIGHT = ["#f03d38", "#ffd140", "#40bf66", "#3d7bf5", "#ff7dc2"]
BALLS = [("#ff7dc2", "#c9458c", "stripes"), ("#ffffff", "#8a6ad0", "rainbow"), ("#3d7bf5", "#1f4fb8", "stars"),
         ("#40bf66", "#1f8a43", "checks"), ("#ffd140", "#cf9c12", "dots"), ("#9938f2", "#6812b8", "dots")]

# safe: x, y, width, height of the art safe area, from Apple's creative-assets specification.
# clouds: (x, y, size). balloons: (x, y, radius, colors, tilt). balls: (x, y, radius), colored in BALLS order.
ASSETS = {
    "product-page-header": dict(
        size=(3840, 1646), safe=(1097, 493, 1646, 661), sun=(.80, .58), rainbow=(.80, 46), hills=(250, 120),
        clouds=[(330, 330, 300), (3560, 280, 260), (1020, 215, 190), (2870, 235, 200), (3330, 905, 170), (400, 1010, 180)],
        balloons=[(520, 560, 240, LEFT, -6), (3330, 640, 290, RIGHT, 5)],
        balls=[(880, 1110, 105), (2960, 1060, 120), (240, 1230, 92), (3640, 1190, 98), (790, 1290, 76), (3050, 1330, 82)],
        stars=[(860, 470, 62, -20), (2990, 500, 56, 18)], flower=66, confetti=40,
        title=232, tagline=78, hero=None),
    "search-result": dict(
        size=(3840, 2560), safe=(836, 765, 2168, 1030), sun=(.56, .41), rainbow=(.815, 56), hills=(370, 180),
        clouds=[(360, 430, 330), (3500, 390, 300), (1150, 330, 230), (2720, 300, 240), (3390, 1590, 210), (430, 1660, 220)],
        balloons=[(440, 920, 300, LEFT, -6), (3410, 1000, 345, RIGHT, 5)],
        balls=[(690, 1730, 135), (3175, 1720, 150), (270, 1990, 115), (3600, 1940, 125), (1010, 2090, 95), (2860, 2140, 105)],
        stars=[(900, 640, 76, -20), (2930, 600, 70, 18)], flower=84, confetti=60,
        # Search results have room for a balloon of their own inside the safe area, above the name.
        title=290, tagline=108, hero=(1920, 935, 145)),
}

NAME = "Mo the Painter"  # the app's name is the same in every language

# The tagline is the App Store subtitle (30 characters at most). de, es, fr, it, ja, pt-BR, ro and zh-Hans
# come from AppStore/Listings/. Written without a native review: have a speaker read them before release.
TAGLINES = {
    "EN": "Coloring fun for the family",
    "ar": "متعة التلوين لكل العائلة",
    "de": "Malspaß für die ganze Familie",
    "es": "Colorear en familia",
    "fr": "Coloriage en famille",
    "hi": "पूरे परिवार के लिए रंग-मस्ती",
    "id": "Seru mewarnai untuk keluarga",
    "it": "Colorare in famiglia",
    "ja": "家族で楽しむ、やさしいぬり絵",
    "ko": "온 가족이 즐기는 색칠놀이",
    "nl": "Kleurpret voor het hele gezin",
    "pl": "Kolorowanie dla całej rodziny",
    "pt-BR": "Colorir em família",
    "ro": "Colorat pentru toată familia",
    "ru": "Раскраска для всей семьи",
    "tr": "Tüm aile için boyama keyfi",
    "vi": "Tô màu vui cho cả gia đình",
    "zh-Hans": "全家都爱的轻松涂色",
    "zh-Hant": "全家都能輕鬆塗色",
}


def balloon(cx, cy, r, colors, rot=0):
    """A hot air balloon: striped envelope, ropes and a basket. (cx, cy) is the envelope's center."""
    sw = r * .075
    eid = f"env{int(cx)}"
    n = len(colors)
    left = cx - r
    stripes = "".join(
        f'<rect x="{left + k * 2 * r / n - 1:.1f}" y="{cy - r * 1.1:.1f}" width="{2 * r / n + 2:.1f}" height="{r * 2.2:.1f}" fill="{c}"/>'
        for k, c in enumerate(colors))
    dividers = "".join(
        f'<line x1="{left + k * 2 * r / n:.1f}" y1="{cy - r * 1.1:.1f}" x2="{left + k * 2 * r / n:.1f}" y2="{cy + r * 1.1:.1f}" '
        f'stroke="{INK}" stroke-width="{sw * .8:.1f}"/>' for k in range(1, n))
    bx0, bx1 = cx - r * .30, cx + r * .30
    by = cy + r * 1.42
    # Envelope outline: a circle on top that narrows into the basket's ropes.
    env = (f'M{cx - r:.1f} {cy:.1f} A{r:.1f} {r:.1f} 0 0 1 {cx + r:.1f} {cy:.1f} '
           f'C{cx + r:.1f} {cy + r * .55:.1f} {bx1 + r * .15:.1f} {cy + r * .95:.1f} {bx1:.1f} {by - r * .02:.1f} '
           f'L{bx0:.1f} {by - r * .02:.1f} C{bx0 - r * .15:.1f} {cy + r * .95:.1f} {cx - r:.1f} {cy + r * .55:.1f} {cx - r:.1f} {cy:.1f} Z')
    basket = (f'<rect x="{bx0:.1f}" y="{by:.1f}" width="{bx1 - bx0:.1f}" height="{r * .34:.1f}" rx="{r * .04:.1f}" fill="#ffad47" '
              f'stroke="{INK}" stroke-width="{sw:.1f}" stroke-linejoin="round"/>'
              f'<line x1="{bx0:.1f}" y1="{by + r * .15:.1f}" x2="{bx1:.1f}" y2="{by + r * .15:.1f}" stroke="{INK}" stroke-width="{sw * .6:.1f}"/>')
    return (f'<g transform="rotate({rot} {cx:.1f} {cy + r * 1.7:.1f})"><defs><clipPath id="{eid}"><path d="{env}"/></clipPath></defs>'
            f'<path d="{env}" fill="#fff"/><g clip-path="url(#{eid})">{stripes}{dividers}</g>'
            f'<ellipse cx="{cx - r * .42:.1f}" cy="{cy - r * .55:.1f}" rx="{r * .16:.1f}" ry="{r * .30:.1f}" fill="#fff" fill-opacity=".55" '
            f'transform="rotate(28 {cx - r * .42:.1f} {cy - r * .55:.1f})"/>'
            f'<path d="{env}" fill="none" stroke="{INK}" stroke-width="{sw:.1f}" stroke-linejoin="round"/>{basket}</g>')


def scene(a):
    W, H = a["size"]
    x0, y0, w, h = a["safe"]
    sw = 30
    rng = random.Random(7)
    xs = list(range(-100, W + 101, 80))

    def curve(fn):
        return " ".join(f"{'M' if n == 0 else 'L'}{x} {fn(x):.1f}" for n, x in enumerate(xs))

    def band(fn, fill):
        return (f'<path d="{curve(fn)} L{W + 100} {H + 100} L-100 {H + 100} Z" fill="{fill}" stroke="{INK}" '
                f'stroke-width="{sw}" stroke-linejoin="round"/>')

    p = [f'<rect width="{W}" height="{H}" fill="#ffd140"/>',
         # soft sun behind the name
         f'<ellipse cx="{W / 2}" cy="{H * .50}" rx="{W * .36}" ry="{H * a["sun"][0]}" fill="#ffe89a" fill-opacity=".7"/>',
         f'<ellipse cx="{W / 2}" cy="{H * .50}" rx="{W * .24}" ry="{H * a["sun"][1]}" fill="#fff4c4" fill-opacity=".6"/>']

    # Rainbow of paint sweeping across the lower part, under the name.
    mid = lambda x: H * a["rainbow"][0] + 85 * math.sin(x / W * 2 * math.pi * 1.1 + .6)
    t = a["rainbow"][1]
    p.append(f'<path d="{curve(mid)}" fill="none" stroke="{INK}" stroke-width="{6 * t + 2 * sw}"/>')
    for k, c in enumerate(RAINBOW):
        p.append(f'<path d="{curve(lambda x, k=k: mid(x) + (k - 2.5) * t)}" fill="none" stroke="{c}" stroke-width="{t + 2}"/>')

    far = lambda x: H - a["hills"][0] - 70 * math.sin(x / W * 2 * math.pi * 1.6 + 1.1)
    near = lambda x: H - a["hills"][1] - 55 * math.sin(x / W * 2 * math.pi * 2.3 + 2.4)
    p.append(band(far, "#ff9f3f"))
    p.append(band(near, "#ff7a35"))

    for x, y, s in a["clouds"]:
        p.append(cloud(x, y, s, sw=.055))
    # Balloons flank the name; they sit outside the safe area, so a crop never cuts the title.
    for x, y, r, colors, tilt in a["balloons"]:
        p.append(balloon(x, y, r, colors, tilt))
    if a["hero"]:
        p.append(balloon(*a["hero"], RAINBOW))
    # Glossy paint balls, like the app icon.
    for (x, y, r), look in zip(a["balls"], BALLS):
        p.append(ball(x, y, r, *look))
    # Flowers on the hills
    for x, c in ((120, "#ff7dc2"), (1500, "#ffffff"), (2330, "#ff7dc2"), (3750, "#ffffff"), (1900, "#9938f2")):
        p.append(flower(x, near(x) - a["flower"] * 2.3, a["flower"], c))
    # Confetti
    cols = ["#ff7dc2", "#ffffff", "#40bf66", "#ff7333", "#9938f2", "#3d7bf5"]
    for n in range(a["confetti"]):
        x, y = rng.uniform(0, W), rng.uniform(0, H * .72)
        if x0 - 40 < x < x0 + w + 40 and y0 - 60 < y < y0 + h + 60:
            continue
        s = rng.uniform(16, 26)
        turn = rng.uniform(0, 180)
        p.append(f'<rect x="{x - s:.0f}" y="{y - s * .55:.0f}" width="{2 * s:.0f}" height="{1.1 * s:.0f}" rx="{s * .3:.0f}" '
                 f'transform="rotate({turn:.0f} {x:.0f} {y:.0f})" fill="{cols[n % 6]}" stroke="{INK}" stroke-width="5"/>')
    for x, y, r, rot in a["stars"]:
        pts = star_path(x, y, r, .52, rot)
        p.append(f'<polygon points="{pts}" fill="#fff" stroke="{INK}" stroke-width="{r * .32:.0f}" stroke-linejoin="round"/>'
                 f'<polygon points="{pts}" fill="#fff" stroke="#fff" stroke-width="{r * .14:.0f}" stroke-linejoin="round"/>')
    return f'<svg class="abs" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{"".join(p)}</svg>'


def page(asset, lang, tmp):
    name, tagline = NAME, TAGLINES[lang]
    assert len(tagline) <= 30, (lang, len(tagline))
    font = FONTS.get(lang, "Rounded")
    rtl = "rtl" if lang == "ar" else "ltr"
    a = ASSETS[asset]
    W, H = a["size"]
    x0, y0, safe_w, safe_h = a["safe"]
    if a["hero"]:  # the name goes under the hero balloon
        top = round(a["hero"][1] + a["hero"][2] * 1.76)
        y0, safe_h = top, y0 + safe_h - top
    fs, ts = a["title"], a["tagline"]
    k = ts / 78
    html = f"""<!doctype html><html lang="{lang}"><meta charset="utf-8"><style>
@font-face{{font-family:Rounded;src:url("file:///System/Library/Fonts/SFNSRounded.ttf");font-weight:100 1000}}
@font-face{{font-family:ArRounded;src:url("file:///System/Library/Fonts/SFArabicRounded.ttf");font-weight:100 1000}}
*{{margin:0;padding:0;box-sizing:border-box}} html,body{{width:{W}px;height:{H}px;overflow:hidden;position:relative}}
.abs{{position:absolute;left:0;top:0}}
.t{{position:absolute;left:{x0}px;width:{safe_w}px;top:{y0}px;height:{safe_h}px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:{34 * k:.0f}px}}
h1{{font:900 {fs}px/1 Rounded;color:#fff;white-space:nowrap;letter-spacing:.004em;-webkit-text-stroke:{fs * .15:.0f}px {INK};paint-order:stroke fill;
text-shadow:0 {fs * .06:.0f}px 0 {INK}}}
h2{{font:800 {ts}px/1.2 {font};color:{INK};white-space:nowrap;background:#fff;padding:{14 * k:.0f}px {54 * k:.0f}px {18 * k:.0f}px;border-radius:999px;border:{10 * k:.0f}px solid {INK};
box-shadow:0 {10 * k:.0f}px 0 {INK}}}
</style><body>{scene(a)}
<div class="t"><h1 id="h">{name}</h1><h2 id="s" dir="{rtl}">{tagline}</h2></div>
<script>document.fonts.ready.then(()=>{{const h=document.getElementById('h'),w=h.getBoundingClientRect().width,m={safe_w - 110};
if(w>m){{const f={fs}*m/w;h.style.fontSize=f+'px';h.style.webkitTextStrokeWidth=f*.15+'px'}}
const s=document.getElementById('s'),v=s.getBoundingClientRect().width;if(v>m)s.style.fontSize={ts}*m/v+'px'}})</script></body></html>"""
    f = tmp / f"{asset}.html"
    f.write_text(html, encoding="utf-8")
    return f


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    lang = args[0] if args else "EN"
    for one in TAGLINES if lang == "all" else [lang]:
        for asset in ASSETS:
            build(asset, one, "--check" in sys.argv)


def build(asset, lang, check):
    a = ASSETS[asset]
    size = a["size"]
    out = ROOT / "AppStore" / lang / "header" / f"{asset}.png"
    with tempfile.TemporaryDirectory() as t:
        render(page(asset, lang, Path(t)), size, out)
    im = Image.open(out)
    assert im.size == size and im.mode == "RGB", (im.size, im.mode)
    print("wrote", out.relative_to(ROOT), im.size, im.mode, flush=True)
    if check:
        x, y, w, h = a["safe"]
        prev = im.copy()
        ImageDraw.Draw(prev).rectangle((x, y, x + w, y + h), outline=(255, 0, 80), width=8)
        prev.save(out.with_name(f"{asset}-safe-area.png"))


if __name__ == "__main__":
    main()
