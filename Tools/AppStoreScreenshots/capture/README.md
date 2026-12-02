# Capturing the App Store screenshots in every language

`../compose.py` designs the images, but it starts from plain screenshots of the real app. This folder takes
those screenshots for all 19 languages on all three devices without anyone tapping: a small UI test opens
the app in each language, paints a cat, opens the color picker and finishes the picture, saving a screenshot
at each step. One run is about a minute; the three devices run side by side, so all of it takes about 20 minutes.

Worked with Xcode 27.2 and iOS 27.2 simulators (December 2026).

## What a run does

1. `reset.sh` installs the app fresh (so no sticker or setting is left from an earlier run) and puts two saved
   drawings from `seed/` into it: a hot air balloon and a cat whose sweater is still white.
2. The test launches the app in the language, opens the balloon with **Keep Coloring** and takes `01`.
3. It relaunches, opens the cat, picks pink and the stripes pattern, paints the sweater, and takes `03` (the
   color picker open) and `02` (the painted cat).
4. It taps **Done** and takes a frame every 0.3 s for the celebration card, `04_0` to `04_11`.
   `../collect.py` picks the best one.

Buttons are found by the app's own translated labels (`Cat`, `Hot Air Balloon`, `Pink`, `Stripes` from
`Localizable.xcstrings`) and by symbol names (`house.fill`, `checkmark`, `xmark`), so the test follows the app
into every language, including Arabic, which mirrors the whole layout. Renaming those strings or symbols breaks it.

## Setup

**1. A daytime build of the app.** From 7 pm the app turns its lavender background night-blue, and the
screenshots should all be lavender. Copy the project somewhere else, make `Evening.isEvening` in
`ColoringModels.swift` return `false`, and build a Release app for the simulator:

```bash
xcodebuild -project ColorBuddySwift.xcodeproj -scheme ColorBuddySwift -configuration Release \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/mo-day build
export SHOTS_APP=/tmp/mo-day/Build/Products/Release-iphonesimulator/ColorBuddySwift.app
```

Do not change the real source for this.

**2. Three simulators**: iPhone 17 Pro Max, iPad Pro 13-inch (M5) and iPhone Duo. Give them a clean status bar:

```bash
xcrun simctl status_bar <udid> override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
```

The iPhone Duo must be open and turned to portrait in the Simulator window. There is no command-line way to
do that. Its inner display is the one that runs the app (2007 x 2853).

**3. The work folder and the test bundle.**

```bash
export SHOTS_WORK=/tmp/mo-shots-work && mkdir -p $SHOTS_WORK
echo '{"phone":"<udid>","pad":"<udid>","duo":"<udid>"}' > $SHOTS_WORK/sims.json
python3 make_project.py $SHOTS_WORK
xcodebuild build-for-testing -project $SHOTS_WORK/proj/Shots.xcodeproj -scheme Shots \
  -destination 'platform=iOS Simulator,id=<phone udid>' -derivedDataPath $SHOTS_WORK/dd
```

## Run

```bash
python3 matrix.py            # every language; or: python3 matrix.py de ja
python3 ../collect.py $SHOTS_WORK/out
python3 ../compose.py all
```

`run.py <phone|pad|duo> <lang>` does one device and language. Finished runs are skipped, and a failed one is
retried, so `matrix.py` can be stopped and started again. If a run fails, `$SHOTS_WORK/out/<lang>/<device>/log.txt`
has the screen tree at the point it got stuck.

## Things that cost time to find

- The app keeps its settings in its own sandbox, not in the simulator-wide preferences that
  `simctl spawn defaults` writes. Resetting them from outside does nothing, which is why every run reinstalls.
  Without that, stickers earned in the first run never show on the card again.
- The weekly limit of five new pictures is kept in the simulator's Keychain. The seeded drawings are saved
  ones, which don't count, but a simulator that was used to color a lot may be locked: `xcrun simctl keychain <udid> reset`.
- XCTest's screenshot of the iPhone Duo's inner display comes out turned upside down and one pixel short, and its
  coordinate taps miss. The test taps relative to elements instead, and `collect.py` turns the picture back.
- The sweater is part 1, a button inside the web canvas. XCTest says it isn't hittable, but a tap relative to it works.
- The celebration card stays for about five seconds, then the library shows. `collect.py` takes a frame from the
  middle of the stretch where the card is showing.

## Changing the pictures

`seed/<device>/` holds the two saved drawings (a JSON of fills and a preview PNG each) and the index.
The cat's `r1` is its sweater, left out on purpose. To use other pictures, color them in the app, copy their
files from the simulator's `Library/Application Support/Artworks/`, and change the names the test looks for.
