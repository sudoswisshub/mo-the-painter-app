"""Openclipart SVG -> ColorBuddy page: original line art on top, traced tappable regions underneath."""
import sys, os, io, re, json
sys.path.append(os.path.dirname(__file__))  # append: numbers.py here would shadow the stdlib module
import numpy as np, cv2, resvg_py
from PIL import Image
from scipy import ndimage
from sanitize import sanitize, to_string, viewbox

W = 1400          # raster width used for region detection
PAD = 0.04        # margin around the art, as a fraction of its size

def convert(src, out_svg, out_png=None):
    root = sanitize(open(src, encoding="utf-8", errors="ignore").read())
    vx, vy, vw, vh = viewbox(root)
    # Drop size attributes; the nested svg is sized by the outer viewBox.
    for k in ("width", "height", "x", "y", "id", "version", "preserveAspectRatio"):
        root.attrib.pop(k, None)
    root.set("viewBox", f"{vx} {vy} {vw} {vh}")
    art = to_string(root)

    H = round(W * vh / vw)
    png = resvg_py.svg_to_bytes(svg_string=art, width=W, height=H, background="white")
    gray = np.asarray(Image.open(io.BytesIO(bytes(png))).convert("L"))
    ink = gray < 170
    # Crop to the ink bounding box so the art fills the page.
    ys, xs = np.nonzero(ink)
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    pad = round(PAD * max(x1 - x0, y1 - y0))
    x0, y0 = max(0, x0 - pad), max(0, y0 - pad)
    x1, y1 = min(W, x1 + pad), min(H, y1 + pad)
    ink = ink[y0:y1, x0:x1]
    h, w = ink.shape

    # Close hairline gaps so a tiny break in a line doesn't merge two areas.
    sealed = cv2.dilate(ink.astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))) > 0
    labels, n = ndimage.label(~sealed)
    # Everything outside the drawing is one background region, even if the art splits it.
    border = set(np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))) - {0}
    if border:
        first = min(border)
        for b in border: labels[labels == b] = first
    sizes = ndimage.sum(np.ones_like(labels), labels, range(n + 1))
    min_area = 0.0004 * w * h
    keep = [i for i in range(1, n + 1) if sizes[i] >= min_area]
    remap = np.zeros(n + 1, np.int32)
    for new, old in enumerate(keep, 1):
        remap[old] = new
    labels = remap[labels]
    # Grow every region into the ink and small gaps so neighbours meet under the lines.
    dist, (iy, ix) = ndimage.distance_transform_edt(labels == 0, return_indices=True)
    grown = labels[iy, ix]
    grown[dist > 0.012 * max(w, h)] = 0

    s = vw / W  # raster px -> art units
    ox, oy = vx + x0 * s, vy + y0 * s
    regions = []
    for k in range(1, len(keep) + 1):
        mask = (grown == k).astype(np.uint8)
        contours, _ = cv2.findContours(mask, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
        parts = []
        for c in contours:
            if cv2.contourArea(c) < min_area * 0.5: continue
            c = cv2.approxPolyDP(c, 1.2, True)[:, 0, :].astype(float)
            pts = " ".join(f"{ox + (px + .5) * s:.1f} {oy + (py + .5) * s:.1f}" for px, py in c)
            parts.append("M" + pts + "Z")
        if parts:
            regions.append((int(mask.sum()), "".join(parts)))
    regions.sort(key=lambda r: -r[0])  # big first so enclosed regions sit on top
    # The app's region map stores ids in a Uint8Array (0 = no region).
    if len(regions) > 254:
        raise SystemExit(f"{src}: {len(regions)} regions; the app supports at most 254")

    bw, bh = w * s, h * s
    lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{ox:.1f} {oy:.1f} {bw:.1f} {bh:.1f}">']
    lines.append(f'<rect x="{ox:.1f}" y="{oy:.1f}" width="{bw:.1f}" height="{bh:.1f}" fill="#ffffff"/>')
    for i, (_, d) in enumerate(regions, 1):
        lines.append(f'<path data-region="r{i}" fill="#ffffff" stroke="none" d="{d}"/>')
    inner = re.sub(r"^<svg\b", f'<svg x="{vx}" y="{vy}" width="{vw}" height="{vh}"', art.strip(), count=1)
    inner = re.sub(r'\s+xmlns="[^"]*"', "", inner, count=1)
    lines.append(inner)
    lines.append("</svg>")
    out = "\n".join(lines)
    open(out_svg, "w").write(out)

    if out_png:  # preview with random colours per region
        rng = np.random.default_rng(1)
        prev = out
        for i in range(1, len(regions) + 1):
            col = "#%02x%02x%02x" % tuple(rng.integers(120, 255, 3))
            prev = prev.replace(f'data-region="r{i}" fill="#ffffff"', f'data-region="r{i}" fill="{col}"', 1)
        p = resvg_py.svg_to_bytes(svg_string=prev, width=500, background="white")
        open(out_png, "wb").write(bytes(p))
    return len(regions), len(out)

if __name__ == "__main__":
    # Optional third argument: where to write a random-colour preview PNG (keep it out of ColoringPages).
    src, dst = sys.argv[1], sys.argv[2]
    preview = sys.argv[3] if len(sys.argv) > 3 else None
    print(os.path.basename(dst), *convert(src, dst, preview))
