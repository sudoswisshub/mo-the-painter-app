"""Writes the Seahorse page: a seahorse made of round pieces that get smaller down to a curled tail, with a snout,
a fin, an eye and a few bubbles. The eye sits inside the head; nothing else overlaps.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/seahorse.py ColorBuddySwift/ColoringPages
"""
import math, os, sys

OUT = sys.argv[1]
W, H = 600, 700


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


# A chain of circles just touching, each smaller than the last, bending to the left as it goes down.
radii = [46, 52, 48, 42, 36, 29, 22]
centers = [(340.0, 150.0)]
heading = math.radians(80)
# Nearly straight at the top, then curling in toward the front at the tail.
turns = [4, 2, 10, 28, 40, 52]
for (previous, current), turn in zip(zip(radii, radii[1:]), turns):
    x, y = centers[-1]
    gap = previous + current + 3
    centers.append((x + gap * math.cos(heading), y + gap * math.sin(heading)))
    heading += math.radians(turn)

regions = [("bg", f"M0 0H{W}V{H}H0Z", None)]
names = ["head", "chest", "belly", "body1", "body2", "body3", "tailtip"]
for name, (x, y), r in zip(names, centers, radii):
    regions.append((name, circle(x, y, r), None))
hx, hy = centers[0]
regions.append(("snout", f"M{hx - 40:.1f} {hy - 14:.1f}H{hx - 130:.1f}A13 13 0 0 0 {hx - 130:.1f} {hy + 12:.1f}H{hx - 42:.1f}Z", None))
regions.append(("eye", circle(hx + 8, hy - 12, 9), None))
cx, cy = centers[1]
regions.append(("fin", circle(cx + 78, cy + 6, 26), None))
for index, (x, y, r) in enumerate([(120, 200, 22), (80, 330, 16), (520, 340, 26), (520, 420, 18)]):
    regions.append((f"bubble{index + 1}", circle(x, y, r), None))
tx, ty = centers[-1]


lines = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}">',
         f'<rect x="0" y="0" width="{W}" height="{H}" fill="#ffffff"/>']
for name, path, _ in regions:
    if path:
        lines.append(f'<path data-region="{name}" fill="#ffffff" stroke="none" d="{path}"/>')
lines.append('<g fill="none" stroke="#111111" stroke-width="7" stroke-linejoin="round" stroke-linecap="round">')
for name, path, outline in regions:
    if name != "bg":
        lines.append(f'<path d="{outline or path}"/>')
lines.append('</g>')
lines.append('</svg>')

with open(os.path.join(OUT, "seahorse.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
print([(round(x), round(y)) for x, y in centers])
