#!/usr/bin/env python3
"""Turns raw simulator screenshots into designed App Store images.

Reads   AppStore/<lang>/<device>/NN-*.png          raw simulator screenshots
Writes  AppStore/<lang>/framed/<device>/NN-*.png   same pixel size, no alpha
        AppStore/<lang>/framed/iPhone-6.3/NN-*.png  the iPhone-6.9 image at 1206 x 2622

The picture in each screenshot is cut out and jumps out of the device, in front of one
coloring-book scene that runs on from each image to the next.

Usage:  python3 Tools/AppStoreScreenshots/compose.py [lang|all] [out-dir] [device/NN ...]
Needs:  macOS, Google Chrome, Pillow, and Xcode (for Apple's screen-corner masks).
To localize: add the language to CAPTIONS and put its raw screenshots in AppStore/<lang>/ (see collect.py).
"""
import math
import random
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
if not (ROOT / "AppStore").exists():
    ROOT = Path.cwd()
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
INK = "#1b1840"

# Keep these true: 200+ pictures and 35 stickers. Count the pages the app offers, not the SVG files
# (retired pages keep theirs); the stickers are the Sticker enum in StickerBook.swift.
# Four shots per language, two lines each. Translations follow the app's own wording (Localizable.xcstrings).
# Written without a native review: have a speaker of each language read them before upload.
CAPTIONS = {
    "EN": {"01": ("200+ pictures", "to color"), "02": ("Tap a part,", "fill it in!"), "03": ("Glitter, patterns", "& rainbow paint"), "04": ("35 stickers", "to earn")},
    "ar": {"01": ("أكثر من 200 صورة", "للتلوين"), "02": ("المس أي جزء", "ولوّنه!"), "03": ("بريق وأنماط", "وألوان قوس قزح"), "04": ("35 ملصقًا", "في انتظارك")},
    "de": {"01": ("200+ Bilder", "zum Ausmalen"), "02": ("Tippen und", "schon bunt!"), "03": ("Glitzer, Muster", "& Regenbogenfarben"), "04": ("35 Sticker", "zum Sammeln")},
    "es": {"01": ("200+ dibujos", "para colorear"), "02": ("Toca una parte", "¡y coloréala!"), "03": ("Purpurina, patrones", "y pintura arcoíris"), "04": ("35 pegatinas", "por conseguir")},
    "fr": {"01": ("200+ images", "à colorier"), "02": ("Touche une zone", "et colorie\u00a0!"), "03": ("Paillettes, motifs", "et peinture arc-en-ciel"), "04": ("35 autocollants", "à gagner")},
    "hi": {"01": ("200+ चित्र", "रंग भरने के लिए"), "02": ("छुओ और", "रंग भरो!"), "03": ("ग्लिटर, पैटर्न", "और इंद्रधनुषी रंग"), "04": ("35 स्टिकर", "पाने के लिए")},
    "id": {"01": ("200+ gambar", "untuk diwarnai"), "02": ("Ketuk bagian,", "langsung berwarna!"), "03": ("Glitter, pola", "& cat pelangi"), "04": ("35 stiker", "untuk diraih")},
    "it": {"01": ("200+ disegni", "da colorare"), "02": ("Tocca una parte", "e colorala!"), "03": ("Brillantini, motivi", "e colori arcobaleno"), "04": ("35 adesivi", "da conquistare")},
    "ja": {"01": ("200種類以上の", "ぬり絵"), "02": ("タップして", "ぬっちゃおう！"), "03": ("キラキラ、もよう、", "にじいろの絵の具"), "04": ("35まいの", "シールをあつめよう")},
    "ko": {"01": ("200개 이상의", "색칠 그림"), "02": ("눌러서", "색칠해요!"), "03": ("글리터, 무늬,", "무지개 물감"), "04": ("스티커 35개", "모아 보세요")},
    "nl": {"01": ("200+ plaatjes", "om te kleuren"), "02": ("Tik op een deel", "en kleur het in!"), "03": ("Glitter, patronen", "& regenboogverf"), "04": ("35 stickers", "om te verdienen")},
    "pl": {"01": ("200+ obrazków", "do kolorowania"), "02": ("Dotknij i", "pokoloruj!"), "03": ("Brokat, wzory", "i tęczowa farba"), "04": ("35 naklejek", "do zdobycia")},
    "pt-BR": {"01": ("200+ desenhos", "para colorir"), "02": ("Toque numa parte", "e pinte!"), "03": ("Glitter, estampas", "e tinta arco-íris"), "04": ("35 figurinhas", "para ganhar")},
    "ro": {"01": ("200+ desene", "de colorat"), "02": ("Atinge o zonă", "și colorează!"), "03": ("Sclipici, modele", "și vopsea curcubeu"), "04": ("35 de abțibilduri", "de câștigat")},
    "ru": {"01": ("200+ картинок", "для раскрашивания"), "02": ("Нажми на часть", "и раскрась!"), "03": ("Блёстки, узоры", "и радужные краски"), "04": ("35 наклеек", "ждут тебя")},
    "tr": {"01": ("200'den fazla", "boyama resmi"), "02": ("Bir parçaya dokun,", "hemen boyansın!"), "03": ("Simler, desenler", "ve gökkuşağı boyası"), "04": ("35 çıkartma", "seni bekliyor")},
    "vi": {"01": ("200+ tranh", "để tô màu"), "02": ("Chạm vào một phần", "là tô màu ngay!"), "03": ("Kim tuyến, họa tiết", "và màu cầu vồng"), "04": ("35 hình dán", "đang chờ bạn")},
    "zh-Hans": {"01": ("200多幅图画", "等你涂色"), "02": ("点一点，", "马上上色！"), "03": ("亮片、图案", "和彩虹颜料"), "04": ("35张贴纸", "等你来收集")},
    "zh-Hant": {"01": ("200多幅圖畫", "等你塗色"), "02": ("點一點，", "馬上上色！"), "03": ("亮粉、圖案", "和彩虹顏料"), "04": ("35張貼紙", "等你來收集")},
}

# Fonts per language: SF Rounded where it has the letters, then the system's own face for the script.
FONTS = {
    "ja": 'Rounded,"Hiragino Maru Gothic ProN","Hiragino Sans",sans-serif',
    "ko": 'Rounded,"Apple SD Gothic Neo",sans-serif',
    "zh-Hans": 'Rounded,"PingFang SC",sans-serif',
    "zh-Hant": 'Rounded,"PingFang TC",sans-serif',
    "ar": 'Rounded,ArRounded,"Geeza Pro",sans-serif',
    "hi": 'Rounded,"Kohinoor Devanagari","Devanagari Sangam MN",sans-serif',
}
NO_SPACING = {"ar", "hi", "ja", "ko", "zh-Hans", "zh-Hant"}   # scripts that join or don't use spaces: no letter or word spacing

# sky, far hill, near hill, accent
THEMES = {
    "01": ("#ffd140", "#ff9f3f", "#ff7a35", "#ffe89a"),
    "02": ("#5fdcb0", "#2fb97f", "#1f9d69", "#a9f2d5"),
    "03": ("#ff8fc9", "#b064f5", "#9338f2", "#ffc4e3"),
    "04": ("#5cc6ff", "#3d7bf5", "#2b5fd9", "#b5e5ff"),
}
RAINBOW = ["#f03d38", "#ffad47", "#ffd140", "#40bf66", "#3d7bf5", "#9938f2"]

# Sizes are shares of the image width. border/radius follow Apple's simulator chrome.
#   font: headline size, head: device top, dev: screen width, art: lowest row that is still picture
#   pop: (scale, dx, dy) per shot: the cut-out's size next to the one on screen, and its shift.
DEVICES = {
    "iPhone-6.9": dict(font=.130, head=.425, dev=.760, border=18 / 440, metal=5 / 440, radius=80 / 440, screen_r=62 / 440,
                       art=.86, island=True, buttons="phone", card_r=.098,
                       pop={"01": (1.60, 0, .0), "02": (1.26, 0, .105), "04": (1.26, 0, .0)}),
    "iPad-13": dict(font=.094, head=.292, dev=.715, border=40 / 1032, metal=6 / 1032, radius=64 / 1032, screen_r=30 / 1032,
                    art=.915, island=False, buttons="pad", card_r=.098,
                    pop={"01": (1.30, 0, -.022), "02": (1.06, 0, .004), "04": (2.25, 0, .0)}),
    "iPhone-Duo": dict(font=.097, head=.302, dev=.740, border=18 / 669, metal=5 / 669, radius=72 / 669, screen_r=56 / 669,
                       art=.84, island=False, buttons="duo", card_r=.098,
                       pop={"01": (1.32, 0, -.022), "02": (1.08, 0, .004), "04": (1.36, 0, .0)}),
}


# ---------- cutting the picture out ----------

def key_mask(im, color, tol=10):
    diff = ImageChops.difference(im, Image.new("RGB", im.size, color)).split()
    worst = ImageChops.lighter(ImageChops.lighter(diff[0], diff[1]), diff[2])
    return worst.point(lambda v: 255 if v <= tol else 0)


def grow(mask, px):
    while px > 0:
        step = min(px, 4)
        mask = mask.filter(ImageFilter.MaxFilter(step * 2 + 1))
        px -= step
    return mask


def find_art(shot, cfg):
    """The picture's rectangle on screen and its sky color."""
    W, H = shot.size
    sky = shot.getpixel((W // 2, 0))
    best = None
    for color in ((115, 199, 250), (142, 201, 255)):
        m = key_mask(shot, color, 6).crop((0, 0, W, int(H * cfg["art"])))
        n = m.histogram()[255]
        if best is None or n > best[0]:
            best = (n, color, m.getbbox())
    return best[2], best[1]


def component(solid, seed):
    m = solid.copy()
    ImageDraw.floodfill(m, seed, 128)
    return m.point(lambda v: 255 if v == 128 else 0)


def cutouts(shot, cfg, number):
    """[(name, RGBA sticker, its box on screen)], and the screenshot with those pictures lifted off."""
    box, sky = find_art(shot, cfg)
    art = shot.crop(box)
    w, h = art.size
    key = key_mask(art, sky, 10)
    solid = ImageChops.invert(key)
    # Pixels on the line/sky edge are a mix of both: turn them into black with partial alpha.
    r, g, b = art.split()
    t = ImageChops.darker(ImageChops.darker(r.point(lambda v: min(255, int(v * 255 / sky[0]))),
                                            g.point(lambda v: min(255, int(v * 255 / sky[1])))),
                          b.point(lambda v: min(255, int(v * 255 / sky[2]))))
    edge = grow(key, 3)
    alpha = Image.composite(ImageChops.invert(t), Image.new("L", (w, h), 255), edge)
    alpha = Image.composite(Image.new("L", (w, h), 0), alpha, key)
    color = Image.composite(Image.new("RGB", (w, h), (12, 12, 14)), art, edge)

    pieces = []
    if number == "01":
        pieces.append(("main", (w // 2, int(h * .30))))
        for name, box_ in (("cloudA", (int(w * .72), 0, w, int(h * .2))), ("cloudB", (0, int(h * .68), int(w * .42), int(h * .95)))):
            bb = solid.crop(box_).getbbox()
            cx, cy = box_[0] + (bb[0] + bb[2]) // 2, box_[1] + (bb[1] + bb[3]) // 2
            pieces.append((name, (cx, cy)))
    else:
        pieces.append(("main", (w // 2, int(h * .25))))

    out, lifted = [], Image.new("L", (w, h), 0)
    border = max(8, int(shot.width * .011))
    for name, seed in pieces:
        comp = component(solid, seed)
        lifted = ImageChops.lighter(lifted, comp)
        pad = border * 3
        W2, H2 = w + 2 * pad, h + 2 * pad
        a = Image.new("L", (W2, H2), 0)
        a.paste(ImageChops.multiply(alpha, grow(comp, 3)), (pad, pad))
        rgb = Image.new("RGB", (W2, H2), (12, 12, 14))
        rgb.paste(color, (pad, pad))
        # White die-cut rim, like a sticker; enclosed gaps (between the ropes) become white too.
        shape = Image.new("L", (W2, H2), 0)
        shape.paste(comp, (pad, pad))
        rim = grow(shape, border)
        outside = rim.copy()
        ImageDraw.floodfill(outside, (0, 0), 128)
        rim = outside.point(lambda v: 0 if v == 128 else 255)
        rim = rim.filter(ImageFilter.GaussianBlur(border * .35)).point(lambda v: max(0, min(255, (v - 96) * 4)))
        rim = rim.filter(ImageFilter.GaussianBlur(.8))
        st = Image.new("RGBA", (W2, H2), (255, 255, 255, 0))
        st.paste(Image.new("RGBA", (W2, H2), (255, 255, 255, 255)), (0, 0), rim)
        rgb.putalpha(a)
        st = Image.alpha_composite(st, rgb)
        bb = st.getchannel("A").getbbox()
        out.append((name, st.crop(bb), (box[0] - pad + bb[0], box[1] - pad + bb[1], box[0] - pad + bb[2], box[1] - pad + bb[3])))
    clean = shot.copy()
    clean.paste(Image.new("RGB", (w, h), sky), box[:2], grow(lifted, 5))
    if number == "02":  # whisker tips that stick out past the picture's edge, onto the white paper
        for x in (box[0] - 5, box[2]):
            clean.paste((255, 255, 255), (x, box[1] + int(h * .12), x + 5, box[1] + int(h * .6)))
    return out, clean


def reward_card(shot, cfg):
    """The celebration card, cut out along its rounded corners."""
    W, H = shot.size
    # Flood the white card from its upper part; its edge is the box (it holds shadows, so no exact white).
    seed = next((W // 2, y) for y in range(int(H * .2), H) if shot.getpixel((W // 2, y)) == (255, 255, 255))
    flood = shot.copy()
    ImageDraw.floodfill(flood, seed, (255, 0, 255), thresh=90)
    x0, y0, x1, y1 = key_mask(flood, (255, 0, 255), 0).getbbox()
    card = shot.crop((x0 + 2, y0 + 2, x1 - 1, y1 - 1)).convert("RGBA")
    ss = 4
    m = Image.new("L", (card.width * ss, card.height * ss), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, m.width - 1, m.height - 1), int(m.width * cfg["card_r"]), fill=255)
    card.putalpha(m.resize(card.size, Image.LANCZOS))
    return card, (x0, y0, x1, y1)


# ---------- the scene ----------

def cloud(x, y, s, fill="#fff", sw=.05):
    return (f'<g transform="translate({x:.1f} {y:.1f}) scale({s:.2f})"><path d="M-.82 .36 C-1.12 .36 -1.2 -.02 -.88 -.1 '
            f'C-.94 -.5 -.5 -.62 -.32 -.4 C-.16 -.78 .46 -.74 .5 -.28 C.86 -.36 1.1 .0 .84 .36 Z" fill="{fill}" '
            f'stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/></g>')


def star_path(x, y, r, inner=.48, rot=-90):
    return " ".join(f"{x + (r if k % 2 == 0 else r * inner) * math.cos(math.radians(rot + 36 * k)):.1f},"
                    f"{y + (r if k % 2 == 0 else r * inner) * math.sin(math.radians(rot + 36 * k)):.1f}" for k in range(10))


def flower(x, y, s, color):
    petals = "".join(f'<circle cx="{.5 * math.cos(a):.2f}" cy="{.5 * math.sin(a):.2f}" r=".36"/>' for a in [k * 2 * math.pi / 5 for k in range(5)])
    return (f'<g transform="translate({x:.1f} {y:.1f}) scale({s:.1f})" stroke="{INK}" stroke-width=".11" stroke-linejoin="round">'
            f'<path d="M0 .3 C.1 1 -.1 1.5 0 2.2" fill="none"/><g fill="{color}">{petals}</g><circle r=".32" fill="#ffd140"/></g>')


def ball(x, y, r, color, dark, pattern=None):
    """A glossy paint ball, like the ones on the app icon."""
    pid = f"p{int(x)}{int(y)}"
    defs, over = "", ""
    tile = r * .46
    if pattern == "stripes":
        defs = f'<pattern id="{pid}" width="{tile}" height="{tile}" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><rect width="{tile * .42}" height="{tile}" fill="#fff" fill-opacity=".85"/></pattern>'
    elif pattern == "dots":
        defs = f'<pattern id="{pid}" width="{tile}" height="{tile}" patternUnits="userSpaceOnUse" patternTransform="rotate(45)"><circle cx="{tile / 2}" cy="{tile / 2}" r="{tile * .24}" fill="#fff" fill-opacity=".9"/></pattern>'
    elif pattern == "checks":
        defs = f'<pattern id="{pid}" width="{tile}" height="{tile}" patternUnits="userSpaceOnUse"><path d="M0 0h{tile / 2}v{tile / 2}h-{tile / 2}z M{tile / 2} {tile / 2}h{tile / 2}v{tile / 2}h-{tile / 2}z" fill="#fff" fill-opacity=".85"/></pattern>'
    elif pattern == "stars":
        t = r * .62
        defs = f'<pattern id="{pid}" width="{t}" height="{t}" patternUnits="userSpaceOnUse" patternTransform="rotate(12)"><polygon points="{star_path(t / 2, t / 2, t * .34)}" fill="#fff"/></pattern>'
    elif pattern == "rainbow":
        stops = "".join(f'<stop offset="{k / 5}" stop-color="{c}"/>' for k, c in enumerate(RAINBOW))
        defs = f'<linearGradient id="{pid}" x1="0" y1="0" x2="1" y2="1">{stops}</linearGradient>'
    if defs:
        over = f'<circle cx="{x}" cy="{y}" r="{r}" fill="url(#{pid})"/>'
    return (f'<defs>{defs}</defs><circle cx="{x}" cy="{y + r * .13}" r="{r}" fill="{dark}" stroke="{INK}" stroke-width="{r * .13}"/>'
            f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}"/>{over}<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="{INK}" stroke-width="{r * .10}"/>'
            f'<ellipse cx="{x - r * .34}" cy="{y - r * .46}" rx="{r * .26}" ry="{r * .17}" fill="#fff" fill-opacity=".75" transform="rotate(-24 {x - r * .34} {y - r * .46})"/>')


def scene(W, H, number):
    i = int(number) - 1
    sky, far, near, accent = THEMES[number]
    sw = W * .0085
    xs = [k * W / 40 for k in range(-2, 43)]

    def curve(fn):
        return " ".join(f"{'M' if n == 0 else 'L'}{x:.1f} {fn(i + x / W):.1f}" for n, x in enumerate(xs))

    def band(fn, fill):
        return f'<path d="{curve(fn)} L{W * 1.1} {H * 1.1} L{-W * .1} {H * 1.1} Z" fill="{fill}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'

    parts = [f'<rect width="{W}" height="{H}" fill="{sky}"/>']
    # A soft round sun of lighter color behind the headline and device.
    parts.append(f'<circle cx="{W / 2}" cy="{H * .46}" r="{W * .66}" fill="{accent}" fill-opacity=".55"/>')
    # The rainbow of paint that runs through all four images.
    mid = lambda u: H * (.600 + .075 * math.sin(u * 2 * math.pi * .5 + .4))
    t = W * .030
    parts.append(f'<path d="{curve(mid)}" fill="none" stroke="{INK}" stroke-width="{6 * t + 2 * sw}"/>')
    for k, c in enumerate(RAINBOW):
        parts.append(f'<path d="{curve(lambda u, k=k: mid(u) + (k - 2.5) * t)}" fill="none" stroke="{c}" stroke-width="{t + 1.5}"/>')
    f1 = lambda u: H - W * (.315 + .055 * math.sin(u * 4.4 + .6))
    f2 = lambda u: H - W * (.160 + .045 * math.sin(u * 3.5 + 2.2))
    parts.append(band(f1, far))
    parts.append(band(f2, near))
    if number == "01":
        parts += [cloud(W * .075, W * .435, W * .088), cloud(W * .955, W * .065, W * .075)]
    if number == "02":
        parts += [cloud(W * .955, W * .455, W * .085), cloud(W * .045, W * .07, W * .07)]
    if number in ("01", "02"):
        for x, c in ((.055, "#ff7dc2"), (.945, "#ffffff")) if number == "02" else ((.06, "#ffffff"), (.94, "#ff7dc2")):
            parts.append(flower(W * x, f2(i + x) - W * .06, W * .038, c))
    if number == "04":
        rng = random.Random(11)
        cols = ["#ff7dc2", "#ffd140", "#ffffff", "#40bf66", "#ff7333", "#9938f2"]
        for n in range(46):
            x, y = rng.random(), rng.random()
            if not (x < .10 or x > .90) or y * H < W * .30:
                continue
            s = W * rng.uniform(.011, .017)
            X, Y, a = x * W, y * (H * .80), rng.uniform(0, 180)
            parts.append(f'<rect x="{X - s}" y="{Y - s * .55}" width="{2 * s}" height="{1.1 * s}" rx="{s * .3}" transform="rotate({a:.0f} {X:.0f} {Y:.0f})" fill="{cols[n % 6]}" stroke="{INK}" stroke-width="{sw * .5}"/>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{"".join(parts)}</svg>'


def front(W, H, number, dx, dy, dw, dh):
    """Things in front of the device. dx, dy, dw, dh: the device body."""
    p = []
    if number == "03":
        L, R = dx, dx + dw
        small = 1 if H > 2 * W else .84  # tablets: smaller, so they stay off the controls
        for side, y, r, color, dark, pattern in (
                (-1, .163, .074, "#ff7dc2", "#c9458c", "stripes"), (1, .235, .084, "#ffffff", "#8a6ad0", "rainbow"),
                (-1, .46, .066, "#3d7bf5", "#1f4fb8", "stars"), (1, .55, .062, "#ffd140", "#cf9c12", "dots"),
                (-1, .90, .080, "#40bf66", "#1f8a43", "checks"), (1, .86, .076, "#9938f2", "#6812b8", "dots")):
            r *= W * small
            edge = W * .012 + r * 1.06
            x = max(L - r * .45, edge) if side < 0 else min(R + r * .45, W - edge)
            p.append(ball(x, dy + dh * y, r, color, dark, pattern))
    if number == "04":
        for x, y, r, rot in ((dx - W * .005, dy + dh * .20, .070, -104), (dx + dw + W * .005, dy + dh * .27, .084, -78),
                             (dx - W * .002, dy + dh * .70, .082, -80), (dx + dw, dy + dh * .77, .066, -100)):
            x = min(max(x, W * (r + .017)), W * (1 - r - .017))
            pts = star_path(x, y, W * r, .52, rot)
            p.append(f'<polygon points="{pts}" fill="#ffd140" stroke="{INK}" stroke-width="{W * .030}" stroke-linejoin="round"/>'
                     f'<polygon points="{pts}" fill="#ffd140" stroke="#ffd140" stroke-width="{W * .014}" stroke-linejoin="round"/>'
                     f'<ellipse cx="{x - W * r * .16}" cy="{y - W * r * .26}" rx="{W * r * .17}" ry="{W * r * .08}" fill="#fff" fill-opacity=".85" transform="rotate(-30 {x - W * r * .16} {y - W * r * .26})"/>')
    return f'<svg class="abs" width="{W}" height="{H}" viewBox="0 0 {W} {H}">{"".join(p)}</svg>' if p else ""


# ---------- one image ----------

def page(shot_path, device, number, caption, tmp, lang="EN"):
    cfg = DEVICES[device]
    shot = Image.open(shot_path).convert("RGB")
    W, H = shot.size
    sw = round(W * cfg["dev"])
    sh = round(sw * H / W)
    k = sw / W
    bd, metal = sw * cfg["border"], sw * cfg["metal"]
    dw, dh = sw + 2 * bd, sh + 2 * bd
    dx, dy = (W - dw) / 2, W * cfg["head"]
    sx, sy = dx + bd, dy + bd

    floats = []

    def place(im, box, scale, shift_x, shift_y, name, cls="pop"):
        f = tmp / f"{device}-{number}-{name}.png"
        im.save(f)
        cx = sx + (box[0] + box[2]) / 2 * k + shift_x * W
        cy = sy + (box[1] + box[3]) / 2 * k + shift_y * W
        w, h = im.width * k * scale, im.height * k * scale
        floats.append(f'<img class="abs {cls}" src="{f.name}" style="left:{cx - w / 2:.1f}px;top:{cy - h / 2:.1f}px;width:{w:.1f}px;height:{h:.1f}px">')

    if number in ("01", "02"):
        pieces, shot = cutouts(shot, cfg, number)
        s, px, py = cfg["pop"][number]
        main = pieces[0][2]
        for name, im, box in pieces[1:]:  # the clouds drift out over the device's edges
            place(im, box, s * .92, (.075 if name == "cloudA" else -.065), (-.02 if name == "cloudA" else .05), name)
        if number == "02":  # feet stay where they are, so it grows upward
            py -= (main[3] - main[1]) * k * (s - 1) / 2 / W
        place(pieces[0][1], main, s, px, py, "main")
    if number == "04":
        card, box = reward_card(shot, cfg)
        s, px, py = cfg["pop"][number]
        place(card, box, s, px, py, "card", "pop card")

    raw = tmp / f"{device}-{number}-screen.png"
    shot.save(raw)
    u = sw / {"iPhone-6.9": 440, "iPad-13": 1032, "iPhone-Duo": 669}[device]
    btn = lambda x, y, w, h: f'<i class="abs" style="left:{x:.1f}px;top:{y:.1f}px;width:{w:.1f}px;height:{h:.1f}px;background:#34343c;border-radius:{u * 2:.1f}px"></i>'
    b = ""
    if cfg["buttons"] == "phone":
        b = "".join(btn(dx - u * 3, dy + y * u, u * 6, h * u) for y, h in ((163, 34), (236, 64), (322, 64))) + btn(dx + dw - u * 3, dy + 242 * u, u * 6, 101 * u)
    elif cfg["buttons"] == "pad":
        b = btn(dx + dw - 137 * u, dy - u * 3, 63 * u, u * 6) + btn(dx + dw - u * 3, dy + 74 * u, u * 6, 52 * u) + btn(dx + dw - u * 3, dy + 137 * u, u * 6, 52 * u)
    else:
        b = "".join(btn(dx + dw - u * 3, dy + y * u, u * 6, h * u) for y, h in ((120, 60), (196, 60)))
    island = ""
    if cfg["island"]:
        island = f'<i class="abs" style="left:{sx + sw * .357:.1f}px;top:{sy + sw * .0315:.1f}px;width:{sw * .286:.1f}px;height:{sw * .084:.1f}px;border-radius:{sw * .05:.1f}px;background:#000"></i>'
    r_out, r_in = sw * cfg["radius"], sw * cfg["screen_r"]
    fs = W * cfg["font"]
    html = f"""<!doctype html><html lang="{lang}" dir="{"rtl" if lang == "ar" else "ltr"}"><meta charset="utf-8"><style>
@font-face{{font-family:Rounded;src:url("file:///System/Library/Fonts/SFNSRounded.ttf");font-weight:100 1000}}
@font-face{{font-family:ArRounded;src:url("file:///System/Library/Fonts/SFArabicRounded.ttf");font-weight:100 1000}}
*{{margin:0;padding:0;box-sizing:border-box}} html,body{{width:{W}px;height:{H}px;overflow:hidden;position:relative}}
.abs{{position:absolute;left:0;top:0}}
h1{{position:absolute;left:0;width:{W}px;top:{W * .028 + (W * cfg['head'] - W * .028 - fs * 2.08) / 2 - fs * .02:.1f}px;text-align:center;
font:900 {fs:.1f}px/{1.12 if lang in NO_SPACING else 1.04} {FONTS.get(lang, "Rounded")};{"" if lang in NO_SPACING else "letter-spacing:.004em;word-spacing:.05em;"}color:#fff;white-space:nowrap;
-webkit-text-stroke:{fs * .155:.1f}px {INK};paint-order:stroke fill;text-shadow:0 {fs * .065:.1f}px 0 {INK}}}
.body{{position:absolute;left:{dx:.1f}px;top:{dy:.1f}px;width:{dw:.1f}px;height:{dh:.1f}px;border-radius:{r_out:.1f}px;
background:linear-gradient(100deg,#5a5a63,#2b2b31 18%,#3a3a42 50%,#26262c 82%,#55555e);
box-shadow:0 0 0 {u * .8:.1f}px #15151a,0 {W * .016:.0f}px {W * .05:.0f}px rgba(20,12,60,.45)}}
.glass{{position:absolute;inset:{metal:.1f}px;border-radius:{r_out - metal:.1f}px;background:#000}}
.screen{{position:absolute;left:{sx:.1f}px;top:{sy:.1f}px;width:{sw}px;height:{sh}px;border-radius:{r_in:.1f}px}}
.pop{{filter:drop-shadow(0 {W * .012:.0f}px {W * .012:.0f}px rgba(20,12,60,.42))}}
.card{{border-radius:{cfg['card_r'] * 100:.1f}% / auto;filter:drop-shadow(0 0 {W * .002:.1f}px {INK}) drop-shadow(0 {W * .016:.0f}px {W * .02:.0f}px rgba(20,12,60,.5))}}
</style><body><div class="abs">{scene(W, H, number)}</div>
<h1>{caption[0].replace('&', '&amp;')}<br>{caption[1].replace('&', '&amp;')}</h1>
{b}<div class="body"><div class="glass"></div></div><img class="screen" src="{raw.name}">{island}
{front(W, H, number, dx, dy, dw, dh)}{''.join(floats)}
<script>document.fonts.ready.then(()=>{{const h=document.querySelector('h1'),r=document.createRange();r.selectNodeContents(h);
const w=r.getBoundingClientRect().width,m={W * .885:.0f};if(w>m){{const f={fs:.1f}*m/w;h.style.fontSize=f+'px';h.style.webkitTextStrokeWidth=f*.155+'px';h.style.paddingTop=({fs:.1f}-f)+'px'}}}})</script></body></html>"""
    f = tmp / f"{device}-{number}.html"
    f.write_text(html)
    return f, (W, H)


def render(html, size, out):
    out.parent.mkdir(parents=True, exist_ok=True)
    png = html.with_suffix(".out.png")
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1", "--no-first-run",
                    f"--user-data-dir={html.with_suffix('.profile')}", "--allow-file-access-from-files", f"--window-size={size[0]},{size[1]}",
                    f"--screenshot={png}", html.as_uri()], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=90)
    im = Image.open(png).convert("RGB")
    assert im.size == size, (im.size, size)
    im.save(out, optimize=True)


# App Store Connect requires a medium Dynamic Island iPhone size next to the large one.
MEDIUM = ("iPhone-6.3", (1206, 2622))


def medium(large):
    """Writes the medium iPhone image next to a finished large one. The two shapes differ by well under a
    pixel in a thousand, so it is scaled to the height and the spare column is trimmed."""
    width, height = MEDIUM[1]
    im = Image.open(large).convert("RGB")
    scaled = im.resize((round(im.width * height / im.height), height), Image.LANCZOS)
    left = (scaled.width - width) // 2
    out = large.parent.parent / MEDIUM[0] / large.name
    out.parent.mkdir(parents=True, exist_ok=True)
    scaled.crop((left, 0, left + width, height)).save(out, optimize=True)


def main():
    arg = sys.argv[1] if len(sys.argv) > 1 else "EN"
    langs = [l for l in CAPTIONS if (ROOT / "AppStore" / l).exists()] if arg == "all" else [arg]
    only = sys.argv[3:]  # e.g. iPhone-6.9/01
    for lang in langs:
        base = ROOT / "AppStore" / lang
        dest = Path(sys.argv[2]) / lang if len(sys.argv) > 2 else base / "framed"
        jobs = []
        with tempfile.TemporaryDirectory() as t:
            for device in DEVICES:
                for raw in sorted((base / device).glob("[0-9][0-9]-*.png")):
                    n = raw.name[:2]
                    if n not in CAPTIONS[lang] or (only and not any(f"{device}/{n}".startswith(o) for o in only)):
                        continue
                    jobs.append((device, raw, n))

            def one(job):
                device, raw, n = job
                html, size = page(raw, device, n, CAPTIONS[lang][n], Path(t), lang)
                render(html, size, dest / device / raw.name)
                if device == "iPhone-6.9":
                    medium(dest / device / raw.name)
                return f"wrote {lang} {device} {raw.name} {size}"
            with ThreadPoolExecutor(max_workers=4) as pool:
                for line in pool.map(one, jobs):
                    print(line, flush=True)


if __name__ == "__main__":
    main()
