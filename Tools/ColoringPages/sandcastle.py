"""Writes the Sandcastle page: a sandcastle with a keep, two towers, a door and a flag, a bucket, sand and a sun.
The door sits inside the keep; the flagpole and the bucket's handle are lines.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/sandcastle.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
SAND = 560


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


def tower(left, right, top):
    """A tower with three crenellations along its top."""
    step = (right - left) / 5
    x = [left + i * step for i in range(6)]
    notch = 22
    return (f"M{x[0]} {SAND}V{top}H{x[1]}V{top - notch}H{x[2]}V{top}H{x[3]}V{top - notch}H{x[4]}V{top}H{x[5]}V{SAND}Z")


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(100, 110, 50), None),
    ("sand", f"M0 {SAND}H{W}V{H}H0Z", f"M0 {SAND}H{W}"),
    ("tower1", tower(120, 220, 440), None),
    ("tower2", tower(380, 480, 440), None),
    ("keep", tower(220, 380, 390), None),
    ("door", f"M275 {SAND}V505A25 25 0 0 1 325 505V{SAND}Z", None),
    ("flag", "M300 300L355 322L300 344Z", None),
    ("pole", None, "M300 390V300"),
    ("bucket", "M495 600H575L585 650H485Z", None),
    ("handle", None, "M495 600A40 30 0 0 1 575 600"),
]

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

with open(os.path.join(OUT, "sandcastle.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
