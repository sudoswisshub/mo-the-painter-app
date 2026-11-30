"""Writes the Anchor page: an anchor with a ring, a shank, a two-piece stock, curved arms and two flukes,
over a wavy line of water with a few bubbles. Nothing overlaps, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/anchor.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", False),
    ("ring", circle(300, 140, 44) + circle(300, 140, 24), True),
    ("shank", "M285 184H315V535H285Z", False),
    ("stock1", "M215 232H285V262H215Z", False),
    ("stock2", "M315 232H385V262H315Z", False),
    # The curved arms in one piece, ending in a pointed fluke at each side.
    ("arms", "M110 380C140 540 225 590 300 590C375 590 460 540 490 380L405 430C395 490 350 535 300 535C250 535 205 490 195 430Z", False),
    ("bubble1", circle(110, 250, 20), False),
    ("bubble2", circle(500, 300, 26), False),
    ("bubble3", circle(470, 190, 14), False),
]

lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, evenodd in regions:
    rule = ' fill-rule="evenodd"' if evenodd else ""
    lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none"{rule} d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
lines += [f'<path d="{path}"/>' for name, path, _ in regions if name != "bg"]
lines.append('<path d="M20 640Q80 610 140 640T260 640T380 640T500 640T580 640"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "anchor.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
