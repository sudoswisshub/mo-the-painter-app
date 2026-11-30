"""Writes the Toothbrush page: a toothbrush with bristles and a blob of toothpaste on it, a tube of toothpaste with a cap
beside it, and a few bubbles. Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/toothbrush.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def rounded(x, y, w, h, r):
    return (f"M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}A{r} {r} 0 0 1 {x + w - r} {y + h}"
            f"H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z")


def rect(x0, y0, x1, y1):
    return f"M{x0} {y0}H{x1}V{y1}H{x0}Z"


regions = [("bg", f"M0 0H{W}V{H}H0Z")]
# The toothpaste on the brush: a wavy blob lying on the bristles.
regions.append(("paste", "M350 150C350 105 395 95 420 120C450 100 490 125 470 160C500 180 470 210 440 195C420 215 380 210 370 190C340 195 330 165 350 150Z"))
# The brush: bristles, the head and the handle.
for index in range(5):
    x = 345 + index * 22
    regions.append((f"bristle{index + 1}", rect(x, 215, x + 16, 255)))
regions.append(("head", rounded(335, 255, 120, 70, 24)))
regions.append(("handle", "M375 325H415V560A20 20 0 0 1 375 560Z"))
# The tube and its cap.
regions.append(("cap", rounded(120, 300, 80, 50, 10)))
regions.append(("tube", "M105 350H215L225 560A30 30 0 0 1 195 590H125A30 30 0 0 1 95 560Z"))
regions.append(("label", rect(125, 420, 195, 500)))
for index, (x, y, r) in enumerate([(90, 180, 22), (260, 120, 16), (295, 470, 20), (510, 420, 26), (520, 560, 18)]):
    regions.append((f"bubble{index + 1}", circle(x, y, r)))

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path in regions:
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path in regions if name != "bg"]
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "toothbrush.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
