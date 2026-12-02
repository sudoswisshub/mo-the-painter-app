"""Draws the Santa icons. santa-painter is the app's main icon; santa-face is the version without the brush.
Run from the repository root, then ../variants.py to put the icon into the asset catalog:
    Tools/.venv/bin/python Tools/AppIcons/Santa/make.py
"""
import io, os
import resvg_py
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))

BEARD = ("M262 430C280 540 370 585 512 575C654 585 744 540 762 430C822 450 852 515 832 580"
         "C884 622 868 712 802 728C822 802 752 858 682 836C672 910 580 946 512 904"
         "C444 946 352 910 342 836C272 858 202 802 222 728C156 712 140 622 192 580"
         "C172 515 202 450 262 430Z")

SANTA = f"""
<path d="{BEARD}" transform="translate(0 26)" fill="#0E4A2F" opacity="0.35"/>
<ellipse cx="512" cy="480" rx="252" ry="208" fill="#FFD3B4"/>
<!-- hat -->
<path d="M258 350C262 185 370 82 520 82C690 82 800 190 858 372L772 396C752 322 720 292 690 288L766 350Z" fill="#E23434"/>
<path d="M690 288C672 205 600 150 505 138C640 118 760 190 812 300L772 396C752 322 720 292 690 288Z" fill="#B81F26"/>
<rect x="228" y="288" width="568" height="108" rx="54" fill="#E4EAF2"/>
<rect x="228" y="282" width="568" height="100" rx="50" fill="#FFFFFF"/>
<circle cx="828" cy="408" r="72" fill="#E4EAF2"/><circle cx="826" cy="398" r="68" fill="#FFFFFF"/>
<!-- eyes and brows -->
<ellipse cx="418" cy="472" rx="29" ry="37" fill="#3B2A2E"/><circle cx="429" cy="458" r="11" fill="#FFF"/>
<ellipse cx="606" cy="472" rx="29" ry="37" fill="#3B2A2E"/><circle cx="617" cy="458" r="11" fill="#FFF"/>
<path d="M368 425Q415 392 466 418" stroke="#FFF" stroke-width="26" stroke-linecap="round" fill="none"/>
<path d="M558 418Q609 392 656 425" stroke="#FFF" stroke-width="26" stroke-linecap="round" fill="none"/>
<circle cx="334" cy="522" r="40" fill="#FF8F91" opacity="0.75"/><circle cx="690" cy="522" r="40" fill="#FF8F91" opacity="0.75"/>
<!-- beard -->
<path d="{BEARD}" fill="#FFFFFF"/>
<!-- mouth -->
<path d="M432 632Q512 646 592 632C586 710 552 744 512 744C472 744 438 710 432 632Z" fill="#8E2631"/>
<path d="M462 716Q512 676 562 716Q540 744 512 744Q484 744 462 716Z" fill="#F4767C"/>
<!-- moustache -->
<g id="m">
<path d="M512 568C470 530 400 540 372 590C352 625 310 630 280 608C285 670 350 700 410 680C455 668 495 650 512 625C529 650 569 668 614 680C674 700 739 670 744 608C714 630 672 625 652 590C624 540 554 530 512 568Z" transform="translate(0 14)" fill="#D9E1EC"/>
<path d="M512 568C470 530 400 540 372 590C352 625 310 630 280 608C285 670 350 700 410 680C455 668 495 650 512 625C529 650 569 668 614 680C674 700 739 670 744 608C714 630 672 625 652 590C624 540 554 530 512 568Z" fill="#FFFFFF"/>
</g>
<!-- nose -->
<ellipse cx="512" cy="552" rx="62" ry="53" fill="#F58A7B"/><ellipse cx="491" cy="533" rx="20" ry="13" fill="#FFC2B6"/>
"""

SNOW = "".join(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#FFF" opacity="{o}"/>' for x, y, r, o in
               [(130, 170, 18, .55), (200, 330, 10, .4), (890, 140, 14, .5), (780, 90, 8, .4),
                (100, 520, 9, .35), (930, 590, 12, .4), (110, 880, 14, .35), (920, 900, 9, .35)])

BRUSH = """<g transform="translate(792 790) rotate(-42)">
<rect x="-34" y="52" width="68" height="330" rx="34" fill="#F2A93B"/>
<rect x="2" y="52" width="32" height="330" rx="16" fill="#D98E22"/>
<rect x="-42" y="-14" width="84" height="86" rx="12" fill="#C9D2DE"/>
<rect x="-42" y="18" width="84" height="14" fill="#9EABBD"/>
<path d="M-40 -14C-62 -72 -28 -116 6 -158C14 -112 62 -76 40 -14Z" fill="#3F7BF2"/>
<ellipse cx="-16" cy="-62" rx="9" ry="22" fill="#86B4FF"/>
</g>"""

def svg(extra=""):
    return f"""<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
<defs><linearGradient id="bg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2C8C60"/><stop offset="1" stop-color="#1E734B"/></linearGradient></defs>
<rect width="1024" height="1024" fill="url(#bg)"/>{SNOW}{SANTA}{extra}</svg>"""

icons = {}
for name, extra in [("santa-face", ""), ("santa-painter", BRUSH)]:
    text = svg(extra)
    open(os.path.join(HERE, f"{name}.svg"), "w").write(text)
    icon = Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=text, width=1024)))).convert("RGB")
    icon.save(os.path.join(HERE, f"{name}.png"))
    icons[name] = icon

# Preview sheet: both icons as the home screen masks them, large and small.
def masked(icon, size):
    big = size * 4
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, big - 1, big - 1), radius=int(big * 0.2237), fill=255)
    return icon.resize((size, size), Image.LANCZOS), mask.resize((size, size), Image.LANCZOS)

sheet = Image.new("RGB", (1000, 700), "#EEF0F4")
for column, icon in enumerate(icons.values()):
    left = 60 + column * 480
    for size, x, y in [(400, left, 50), (120, left + 40, 500), (60, left + 200, 530), (40, left + 300, 540)]:
        image, mask = masked(icon, size)
        sheet.paste(image, (x, y), mask)
sheet.save(os.path.join(HERE, "preview.png"))
