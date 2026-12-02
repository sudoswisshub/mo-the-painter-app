# Third-Party SVG Sources

The app ships cleaned, app-ready SVG coloring pages in `ColorBuddySwift/ColoringPages`.

## Openclipart / Public Domain

A page is made from an Openclipart drawing only if it is listed in `Tools/ColoringPages/sources.txt` with that
drawing's address. Every other page is an original drawing made for Mo the Painter: `house`, `balloons`, `gift`, `icecream`, `robot`, `castle`, `snowman`, `mandala`,
`shapes`, `ladybug`, `hotairballoon`, `turtle`, `penguin`, `pizza`, `kite`, `whale`, `bus`, `cactus`,
`octopus`, `crown`, `umbrella`, `donut`, `bird`, `bee`, `tractor`, `frog`, `watermelon`, `treasure`, `mountains`, `firetruck`, `pig`, `helicopter`, `drum`, `fox`, `crab`, `lighthouse`, `strawberry`, `hedgehog`, `duck`, `sheep`, `cookies`, `submarine`, `guitar`, `volcano`, `beach`, `cow`, `bicycle`, `chick`, `cake`, `camping`, `unicorn`, `mouse`, `burger`, `panda`, `digger`, `dolphin`, `police`, `tiger`, `planets`, `hotdog`, `flowerpot`, `pancakes`, `snake`, `jellyfish`, `lollipops`, `koala`, `ambulance`, `fishbowl`, `grapes`, `meadow`, `sea`, `space`, `stainedglass`, `quilt`, `pumpkin`, `ghost`, `christmastree`, `gingerbread`, `eastereggs`, `city`, `farm`, `honeycomb` and `heartspattern` were written
directly as SVG or by a script, and the newer ones each come from a script in `Tools/ColoringPages/`. The Draw scenes
(`meadow`, `sea`, `space`, `city`, `farm`) come from `Tools/ColoringPages/scenes.py`, and the patterns (`stainedglass`,
`quilt`, `honeycomb`, `heartspattern`) from `Tools/ColoringPages/patterns.py`, and the Halloween and Easter pages (`pumpkin`, `ghost`, `eastereggs`) from
`Tools/ColoringPages/halloween.py`, and the winter pages (`christmastree`, `gingerbread`) from
`Tools/ColoringPages/winter.py`.

Openclipart releases all of its clip art
into the public domain (CC0 1.0), so the drawings can be copied, modified, and used commercially without
permission or attribution.

Each Openclipart page keeps the
original line art on top and adds traced, tappable `data-region` shapes underneath. To regenerate a page:

```
python3 Tools/ColoringPages/convert.py <downloaded.svg> ColorBuddySwift/ColoringPages/<page>.svg
```

The converter needs `numpy opencv-python-headless pillow scipy resvg-py`. They are installed in `Tools/.venv`
(ignored by git); recreate it with `python3 -m venv Tools/.venv && Tools/.venv/bin/pip install numpy opencv-python-headless pillow scipy resvg-py`.

After adding or changing a page, refresh the library thumbnails in the asset catalog:

```
Tools/.venv/bin/python Tools/ColoringPages/thumbnails.py
```

A new page also needs a case in `ColoringPage`, a category entry, a translated title in
`Localizable.xcstrings`, and its SVG added to the Xcode project.

Before replacing a page, confirm the drawing's Openclipart detail page still lists it as public domain.
