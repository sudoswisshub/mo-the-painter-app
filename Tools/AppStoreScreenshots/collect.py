#!/usr/bin/env python3
"""Turns what a capture run saved into the raw screenshots compose.py reads.

Reads   <capture-dir>/<lang>/<phone|pad|duo>/01.png 02.png 03.png 04_0.png ... 04_N.png
Writes  AppStore/<lang>/<iPhone-6.9|iPad-13|iPhone-Duo>/01-vehicle.png 02-coloring.png 03-palette.png 04-celebration.png

The celebration card is on screen for about five seconds, so the capture saves a frame every
0.3 s. This picks one from the middle of the stretch where the card is showing: after it has
settled and before it goes away. It also puts every image at Apple's exact size. The iPhone Duo's
inner display comes out of XCTest turned upside down and one pixel short, so that one is turned back.

Usage:  python3 Tools/AppStoreScreenshots/collect.py <capture-dir> [lang ...]
"""
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DEVICES = {  # capture name: (folder, exact size, turn 180 degrees)
    "phone": ("iPhone-6.9", (1320, 2868), False),
    "pad": ("iPad-13", (2064, 2752), False),
    "duo": ("iPhone-Duo", (2007, 2853), True),
}
NAMES = {"01": "01-vehicle", "02": "02-coloring", "03": "03-palette"}


def white(im):
    """Share of pure white in the middle of the screen: the card is white, the library behind it is more so."""
    w, h = im.size
    px = im.crop((int(w * .1), int(h * .2), int(w * .9), int(h * .85))).convert("RGB").getdata()
    return sum(1 for p in px if p == (255, 255, 255)) / len(px)


def pick_card(frames):
    values = [white(Image.open(f)) for f in frames]
    candidates = [i for i, v in enumerate(values) if 0.01 < v < 0.30]  # not a blank transition, not the library
    best, run = [], []
    for i in candidates:
        if run and i == run[-1] + 1 and max(values[run[0]:i + 1]) / min(values[run[0]:i + 1]) < 1.2:
            run.append(i)
        else:
            run = [i]
        if len(run) > len(best):
            best = list(run)
    if not best:
        raise SystemExit(f"no celebration card in {frames[0].parent}: white shares {[round(v, 3) for v in values]}")
    return frames[best[int(len(best) * .6)]]


def fit(path, size, turn):
    im = Image.open(path).convert("RGB")
    if turn:
        im = im.rotate(180)
    if im.size != size:
        im = im.resize(size, Image.LANCZOS)
    return im


def main():
    cap = Path(sys.argv[1])
    langs = sys.argv[2:] or sorted(p.name for p in cap.iterdir() if p.is_dir())
    for lang in langs:
        for dev, (folder, size, turn) in DEVICES.items():
            src = cap / lang / dev
            if not (src / "03.png").exists():
                print("skip", lang, dev, "(nothing captured)")
                continue
            frames = sorted(src.glob("04_*.png"), key=lambda f: int(f.stem.split("_")[1]))
            out = ROOT / "AppStore" / lang / folder
            out.mkdir(parents=True, exist_ok=True)
            for n, name in NAMES.items():
                fit(src / f"{n}.png", size, turn).save(out / f"{name}.png", optimize=True)
            chosen = pick_card(frames)
            fit(chosen, size, turn).save(out / "04-celebration.png", optimize=True)
            print("collected", lang, folder, "card frame", chosen.stem)


if __name__ == "__main__":
    main()
