"""Makes the app icons. The Santa icon (Santa/santa-painter.svg) is the main one (AppIcon); the alternates
are made from the lavender one (AppIconLavender) by recoloring its background.

Only the lavender background (its gradient, the palette's shadow and the thumb holes) changes; the
paint dots and the palette stay as they are. Run from the repository root:
    Tools/.venv/bin/python Tools/AppIcons/variants.py
"""
import io, json, os
import numpy as np
import resvg_py
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "ColorBuddySwift", "Assets.xcassets")
SOURCE = os.path.join(ROOT, "AppIconLavender.appiconset", "AppIconLavender.png")

# name: (hue in degrees, saturation multiplier, brightness multiplier)
VARIANTS = {
    "AppIconPink": (330, 1.15, 1.08),
    "AppIconMint": (155, 1.0, 1.0),
    "AppIconSunny": (32, 1.6, 1.12),
    "AppIconSky": (200, 1.25, 1.08),
    "AppIconNight": (235, 0.9, 0.42),
}

# The main icon's drawing, written by Santa/make.py.
SANTA = os.path.join(os.path.dirname(__file__), "Santa", "santa-painter.svg")

image = Image.open(SOURCE).convert("RGB")
rgb = np.asarray(image).astype(np.float64) / 255
r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
top = rgb.max(axis=2)
low = rgb.min(axis=2)
value = top
saturation = np.where(top > 0, (top - low) / np.maximum(top, 1e-9), 0)
# Hue in degrees, the usual way.
delta = np.maximum(top - low, 1e-9)
hue = np.where(top == r, (g - b) / delta % 6, np.where(top == g, (b - r) / delta + 2, (r - g) / delta + 4)) * 60
# The background lavender: blue-violet and soft. The blue and purple paint are far more saturated.
background = (hue > 215) & (hue < 255) & (saturation > 0.12) & (saturation < 0.55)

def save_icon(name, icon):
    folder = os.path.join(ROOT, f"{name}.appiconset")
    os.makedirs(folder, exist_ok=True)
    icon.save(os.path.join(folder, f"{name}.png"))
    with open(os.path.join(folder, "Contents.json"), "w") as f:
        json.dump({"images": [{"filename": f"{name}.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}],
                   "info": {"author": "xcode", "version": 1}}, f, indent=2)
        f.write("\n")
    print(name)

for name, (new_hue, sat_scale, val_scale) in VARIANTS.items():
    out = rgb.copy()
    s = np.clip(saturation * sat_scale, 0, 1)
    v = np.clip(value * val_scale, 0, 1)
    h = new_hue / 360
    # HSV to RGB for the background pixels.
    i = np.floor(h * 6) % 6
    f = h * 6 - np.floor(h * 6)
    p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
    channels = {0: (v, t, p), 1: (q, v, p), 2: (p, v, t), 3: (p, q, v), 4: (t, p, v), 5: (v, p, q)}[int(i)]
    for c in range(3):
        out[..., c] = np.where(background, channels[c], rgb[..., c])
    save_icon(name, Image.fromarray((out * 255).round().astype(np.uint8)))

santa = resvg_py.svg_to_bytes(svg_path=SANTA, width=1024)
save_icon("AppIcon", Image.open(io.BytesIO(bytes(santa))).convert("RGB"))

# Small copies the icon picker in the grown-ups area shows (an app icon set can't be loaded as an image).
for name in ["AppIconLavender", *VARIANTS, "AppIcon"]:
    icon = Image.open(os.path.join(ROOT, f"{name}.appiconset", f"{name}.png")).convert("RGB").resize((180, 180), Image.LANCZOS)
    folder = os.path.join(ROOT, "IconPreviews", f"{name}Preview.imageset")
    os.makedirs(folder, exist_ok=True)
    icon.save(os.path.join(folder, f"{name}Preview.png"))
    with open(os.path.join(folder, "Contents.json"), "w") as f:
        json.dump({"images": [{"filename": f"{name}Preview.png", "idiom": "universal"}],
                   "info": {"author": "xcode", "version": 1}}, f, indent=2)
        f.write("\n")
with open(os.path.join(ROOT, "IconPreviews", "Contents.json"), "w") as f:
    json.dump({"info": {"author": "xcode", "version": 1}}, f, indent=2)
    f.write("\n")
