"""Renders each page's blank line art into the asset catalog, so the library never needs a web view for it.

Run after adding or changing a page:
    Tools/.venv/bin/python Tools/ColoringPages/thumbnails.py
"""
import json, os, re, sys
import resvg_py

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "ColorBuddySwift")
PAGES = os.path.join(ROOT, "ColoringPages")
OUT = os.path.join(ROOT, "Assets.xcassets", "Thumbnails")
LONGEST = 450  # pixels; covers the largest gallery card on a 3x iPhone

def write_json(path, value):
    with open(path, "w") as f:
        json.dump(value, f, indent=2)
        f.write("\n")

os.makedirs(OUT, exist_ok=True)
write_json(os.path.join(OUT, "Contents.json"), {"info": {"author": "xcode", "version": 1}})

for name in sorted(os.listdir(PAGES)):
    if not name.endswith(".svg"):
        continue
    page = name[:-4]
    svg = open(os.path.join(PAGES, name), encoding="utf-8").read()
    box = [float(v) for v in re.search(r'viewBox="([^"]+)"', svg).group(1).replace(",", " ").split()]
    size = {"width": LONGEST} if box[2] >= box[3] else {"height": LONGEST}
    png = bytes(resvg_py.svg_to_bytes(svg_string=svg, **size))

    folder = os.path.join(OUT, f"thumbnail-{page}.imageset")
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, f"thumbnail-{page}.png"), "wb") as f:
        f.write(png)
    write_json(os.path.join(folder, "Contents.json"), {
        "images": [{"filename": f"thumbnail-{page}.png", "idiom": "universal"}],
        "info": {"author": "xcode", "version": 1},
    })
    print(page, len(png))
