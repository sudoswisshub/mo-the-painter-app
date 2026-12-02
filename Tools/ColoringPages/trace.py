"""Redraws an Openclipart SVG as plain black line art, for drawings whose white shapes cover lines behind them:
convert.py drops white fills, so those lines would show through. Run it first, then convert.py on the result:
    Tools/.venv/bin/python -P Tools/ColoringPages/trace.py <downloaded.svg> <traced.svg> [top]
top: erase pieces of ink lying wholly in this fraction of the drawing from the top (a greeting, for example).
"""
import io, sys
import cv2
import numpy as np
import resvg_py
from PIL import Image

src, dst = sys.argv[1:3]
top = float(sys.argv[3]) if len(sys.argv) > 3 else 0
svg = open(src, encoding="utf-8", errors="ignore").read()
png = bytes(resvg_py.svg_to_bytes(svg_string=svg, width=2400, background="white"))
ink = (np.asarray(Image.open(io.BytesIO(png)).convert("L")) < 128).astype(np.uint8)
ink = cv2.copyMakeBorder(ink, 40, 40, 40, 40, cv2.BORDER_CONSTANT)
h, w = ink.shape
n, labels, stats, _ = cv2.connectedComponentsWithStats(ink)
for i in range(1, n):
    if stats[i][4] < 60 or stats[i][1] + stats[i][3] < top * h:
        ink[labels == i] = 0
contours, _ = cv2.findContours(ink, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
paths = []
for c in contours:
    c = cv2.approxPolyDP(c, 0.9, True)[:, 0, :] / 2
    if len(c) > 2:
        paths.append("M" + "L".join(f"{x:g} {y:g}" for x, y in c) + "Z")
with open(dst, "w") as f:
    f.write(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w / 2:g} {h / 2:g}">'
            f'<path fill="#000000" fill-rule="evenodd" d="{"".join(paths)}"/></svg>\n')
