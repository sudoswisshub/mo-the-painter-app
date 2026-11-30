"""Writes the Mailbox page: a rounded mailbox on a post with a red-flag arm, a letter flying in, ground and a sun.
The letter's flap sits inside its envelope, so every outline is drawn whole.

Run from the repository root:
    Tools/.venv/bin/python Tools/ColoringPages/mailbox.py ColorBuddySwift/ColoringPages
"""
import os, sys

OUT = sys.argv[1]
W, H = 600, 700
GROUND = 610


def circle(cx, cy, r):
    return f"M{cx + r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx - r:.1f} {cy:.1f}A{r} {r} 0 1 1 {cx + r:.1f} {cy:.1f}Z"


regions = [
    ("bg", f"M0 0H{W}V{H}H0Z", None),
    ("sun", circle(95, 105, 48), None),
    ("ground", f"M0 {GROUND}H{W}V{H}H0Z", f"M0 {GROUND}H{W}"),
    ("post", f"M235 350H285V{GROUND}H235Z", None),
    ("box", "M150 350V290A110 110 0 0 1 370 290V350Z", None),
    ("slot", "M200 300H320V318H200Z", None),
    ("flagpole", "M385 240H405V350H385Z", None),
    ("flag", "M405 240H465V285H405Z", None),
    ("letter", "M400 430H520V500H400Z", None),
    ("flap", "M400 430L460 475L520 430Z", None),
    ("stamp", "M488 445H508V465H488Z", None),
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

with open(os.path.join(OUT, "mailbox.svg"), "w") as f:
    f.write("\n".join(lines) + "\n")
