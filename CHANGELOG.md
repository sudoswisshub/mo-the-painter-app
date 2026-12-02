# Changelog

## 1.6 (not released yet)

### App Store "What's New" text

> Color Buddy is now Mo the Painter, and this is its biggest update yet!
>
> • Sticker Book: color to earn 35 stickers, unlock new stamps, and print certificates or a sticker sheet
> • More ways to paint: watercolor, highlighter, chalk, dashed and sparkle brushes, new paint patterns, over 20 new stamps, a color-mixing bowl, and one-tap magic colors
> • Color by number, drag to fill, and Kaleidoscope and Snowflake mirror drawing
> • ABC and 123 stamps that say each letter and number aloud
> • Dozens of new pictures: Halloween, winter, Valentine and Easter pages, a windmill, clock, sunflower, seahorse and skateboard, stained glass, quilt, honeycomb, and scenes to draw on, plus a page with your own name
> • Eight background tunes, a calm night-sky look in the evening, and coloring with VoiceOver
> • A color of the day, a picture of the day banner, and a New tab
> • For grown-ups: back up drawings, daily coloring limit, weekly coloring time and streak, choose which pictures to show, picture book PDF, photo frames, app icon colors, music volume, Art Show speed, and Siri shortcuts

### New in this update

- **Mo Unlimited**: five new pictures a week are free, then coloring (saved pictures too) is locked until Monday; a monthly or yearly subscription (the yearly one with a 3-day trial) removes the limit. A picture counts once it has something on it. Viewing, sharing, printing and backups are never locked, and Santa's Calendar's picture of the day is free once a day. `Tests/ColorBuddySwiftTests/Mo.storekit` is for local testing only.
- **Version 1.0 (8)**: the app was never in the App Store. What's New became the What Mo Can Do guide.

- **Santa Edition** (December 1 to 26; a grown-up can turn it off): Santa's Calendar opens a picture a day, snow falls in an evergreen library, and Holidays starts with sixteen new pages (Santa Claus, reindeer, elf, workshop, candy cane, jingle bells, cookies for Santa, best friends (Santa and a reindeer), waving Santa, Santa bunny, Santa panda, Christmas bear, Christmas robin, rocking horse, ornament, angel). Adds the Santa's Helper sticker and a Santa app icon.
- **New name**: the app is now **Mo the Painter** ("Mo" under the icon). Siri answers to both "Mo" and "Mo the Painter". The App Store name, subtitle and screenshots need changing to match in App Store Connect.
- **Color World**: finished pictures come alive in a scene of their own in My Art. Sea animals and boats swim, vehicles drive, animals walk or hop, flyers drift overhead, and the rest rock on the grass. Tapping one makes it jump, play a note and say its name (or play its Talking Pictures recording).
- **Scan My Drawing** (grown-ups area): scan a paper drawing or pick a photo of one; it is traced on the device into a page with real parts to fill and added to My Art. Backups carry scanned pages.
- **Color Together** (off by default): on a FaceTime call, everyone colors the same page with SharePlay. Bucket fills are shared; brush strokes stay on each device.
- **Color Catcher** (off by default): a camera button in the palette catches a real-world color and names the nearest palette color. Finding today's color plays the celebration. Nothing is recorded.
- **Talking Pictures** (off by default): record up to 15 seconds about a finished picture; it plays in the gallery, the Art Show (which waits for it) and Color World, and goes into backups.
- **Picture Puzzle**: any finished drawing in the page gallery plays as a 4, 9 or 16 piece jigsaw.
- **Fridge Door widget**: small, medium and large Home Screen widgets (and StandBy) show the newest finished pictures, a different one each hour.

Setup notes: the app and the new widget extension share the App Group `group.com.alice.turcanu.ColorBuddySwift`, and the app has the Group Activities capability; both need enabling for the App ID in the developer account (automatic signing does this). The app now asks for camera and microphone access only when Color Catcher, Scan My Drawing or Talking Pictures is used, so the App Store privacy answers and age-rating notes should mention them (no data is collected).

### For artists

**Drawing refinements**
- Spray texture keeps its speck size through zoom and reopening; fine specks fit the live layer’s clear and copy bounds.
- Replay can be stopped while preparing, and cancelled requests no longer interrupt newer Pencil strokes.
- Outline-color changes keep their correct undo order with live or queued Pencil strokes.
- Done recognizes a first Pencil mark queued during zoom-map rebuilding; erasing a blank page stays empty.
- Automatic gallery previews wait when drawing or zooming has resumed before capture begins.
- Pencil tool switches close open drawing controls so the next contact can draw or erase immediately.
- Bucket-fill feedback respects holes in shapes, including loops, the pie crust, and clock and compass details.
- Pencil contact interrupts animated zoom at the visible position instead of waiting for the animation to end.
- Zoom and pan limits use the artwork bounds, including pictures with cropped SVG origins.
- Fast stamp trails and bucket sweeps limit repeated sound and haptic requests while keeping every stamp and colored part.
- Rotation and window resizing preserve the drawing, undo history, and zoomed detail as the toolbars reflow.
- Tool and size changes avoid relabeling every picture region, reducing work before the next Pencil mark.
- Fine dots respond to Pencil pressure even without movement.
- Fine strokes keep their width when the Pencil lifts, with more precise coordinates at high zoom and in mirrored drawing.
- Stamp previews and mirrored copies keep their full outlines; cancelled stamp trails no longer leave clipped fragments behind.
- Saved pictures and gallery previews exclude temporary drawing guides, including hint flashes and hover previews.
- Gallery previews keep the newest successful capture when multiple captures overlap.
- Coloring a highlighted part removes its hint flash immediately.
- Tapping outside drawing controls dismisses them without leaving a stray mark.
- Saving and leaving keep the picture steady; drawing resumes after dialogs and the mixer close.
- Undo and Done are available during the first mark, including a mark queued after zooming.
- The size slider fits narrow screens and identifies eraser size correctly for VoiceOver.
- Letter and number stamps resume their sequence when a drawing is reopened. Start Over resets the sequence, and Undo restores it.
- Personalized letter stamps keep combined accented characters and emoji together.
- Replay preserves translucent brush opacity, and undo/redo retain the original fill order.
- The bucket colors over spots the eraser rubbed out earlier, even with the part's own color; brush paint still stays on top. Drawings saved before this open as they were left.
- Color pickup recognizes highlighter strokes, stamp tips, gaps in dotted lines, and the magic brush's visible hue.
- Undo preserves existing stamp edges when removing a nearby brush stroke.
- Pencil and mouse marks started immediately after zooming are retained while the canvas sharpens.
- Switching tools keeps the canvas clear; tap the selected tool again to adjust its size.
- Finer brush and eraser sizes, remembered separately from stamp sizes.
- Short marks and stroke endings are preserved; interrupted strokes are kept when saving, rotating, or backgrounding.
- Fast bucket sweeps fill parts between touch samples, with the whole sweep undone in one step.
- Eraser drags work across parts while preserving outlines.
- More predictable undo during drawing and three-finger redo without shifting the pinch center.

**Fixes and polish**
- The "well done" card after Done sat off-center, with the right-hand buttons pushed off screen, because the new sparkle burst behind it was 520 points wide. It no longer affects the layout (checked on iPhone and iPad).
- Livelier screens: buttons squish under a finger, the evening sky twinkles, a new mixed color pours into its pot with a sparkle, tab changes slide the pictures in, and a restored drawing says "Picture is back!". All of it holds still with Reduce Motion.
- On an opened iPhone Duo turned on its side, the library's buttons move into the strip beside the clock so the tabs get the whole top row.
- "Time for a break!", "All done for today!", "You got a sticker!" and the stamp badge in the sticker book now show in the device's language; they were always English.
- The New tab no longer lists a picture twice when it belongs to two groups (the hearts pattern).
- Picture search and Print a Page match names the same way (ignoring case and accents), and a search typed with a trailing newline or space still finds pages.
- Favorite color picks the same color every time when two are tied.
- Opening For grown-ups and restoring a backup no longer pause the screen while many drawings are read.

**Stickers and rewards**
- Art Legend sticker for finishing 50 pictures, Early Bird for finishing one before 9 in the morning, Weekend Fun for finishing one on a Saturday or Sunday, Super Collector for finishing 20 different pictures, Busy Bee for finishing 3 in one day, Color Mixer for painting with 5 mixed colors, Stamp Fan for trying 10 different stamps, Brush Explorer for trying 6 different brushes, Mirror Master for trying all three mirror styles, Magic Maker for using the magic wand 3 times, Close Look for zooming in on a picture 3 times, Hundred Club for finishing 100 pictures, Pattern Pro for trying 8 different paint patterns, and Heart Collector for adding 5 pictures to Favorites.
- Sticker Book with 35 stickers, earned by finishing pictures (Done) and by coloring in other ways. Stickers stay even if drawings are deleted.
- Stickers earned while coloring (mixing, stamps, brushes, mirror, magic, zoom) pop up at the top of the screen with a chime.
- New stickers appear on the "Great job!" card and in a library banner; the sticker book marks them "New!" and shows the date each was earned.
- Some stickers unlock stamps: Music Note, Fish, Gem, Crown, Sun, Snowflake, Flame (Week Star), Trophy (Art Legend), Bird (Early Bird), Game Controller (Weekend Fun), Puzzle Piece (Super Collector), Magic Wand (Magic Maker), Magnifying Glass (Close Look), Paint Palette (Brush Explorer), Hexagon (Mirror Master), Seal (Stamp Fan), Medal (Hundred Club) and Love Letter (Heart Collector).
- "Great job!" card shows the finished picture and picks one of nine cheers.
- Locked stickers show progress ("2 of 5"); tapping an earned sticker shows it big with confetti.
- Holiday Cheer sticker: finish the Christmas tree, the gingerbread, the stocking, the Easter eggs or the Easter basket.
- Color of the day: a library pill, a sun on that color in the palette, and the Color Hunter sticker.

**Painting**
- Watercolor brush (soft, see-through, layers deepen where they overlap).
- New brushes: Highlighter (flat, see-through tip), Chalk (a grainy, broken line), Dashed (a treasure-map path) and Sparkle (little stars along the line).
- Checks, Zigzag, Diamonds, Waves, Moons, Flowers and Confetti paint patterns.
- Line color: outlines can be black, brown, navy, purple, pink, teal, red or rainbow (saved with the drawing); the row scrolls on a small screen.
- Mix colors: pour two paints into a bowl; mixes like real paint (blue + yellow = green).
- Magic colors wand: fills every part still white, one undo takes it back.
- Drag to fill: drag the paint bucket across the picture (finger, Apple Pencil or pointer).
- Light haptic taps when filling and stamping (iPhone).
- The last brush, stamp and brush size picked are remembered for the next picture.
- Color by number: palette switch shows numbers in each part; numbers vanish when colored right.
- Mirror now steps through Mirror → Kaleidoscope (four corners) → Snowflake (six around the middle).
- Twenty-one new starter stamps: Ladybug, Balloon, Umbrella, House, Tree, Teddy Bear, Gift, Paper Plane, Raindrop, Bell, Birthday Cake, Sailboat, Airplane, Car, Light Bulb, Key, Cup, Rainbow, Rain Cloud, Cat and Dog.
- ABC stamp (spells the artist's name, or the alphabet) and 123 stamp (counts 1–10), both read aloud.
- Shake the device for a surprise color.
- Picking a brush or stamp says its name; pictures and stickers say their names.

**Pictures**
- New pages: Pumpkin, Ghost, Christmas Tree, Gingerbread, Easter Eggs, Stained Glass, Patchwork Quilt, Honeycomb, Hearts, Windmill, Clock, Traffic Light, Ice Pop, Sunflower, Snowflake, Caterpillar, Rainy Day, Pencil, Skateboard, Birdhouse, Taxi, Mailbox, Xylophone, Starfish, Traffic Cone, Fried Egg, Spider, Autumn Leaf, Smoothie, Cherry Pie, Sandcastle, Crayon Box, Motorbike, Igloo, Flag, Paint Pot, Dragonfly, Telescope, Hot Chocolate, Valentine Card, Easter Basket, Seahorse, Mitten, Rain Boots, Beach Ball, Anchor, Dino Egg, Piano, Pineapple, Playground Slide, Candy, Bubbles, Daisy, Ice Cream Truck, Beehive, Lemon, Tulips, Camera, Party Hat, Cheese, Compass, Hammer, Wizard Hat, Alien, Avocado, Ferris Wheel, Lunchbox, Backpack, Soccer Ball, Teapot, Parachute, Sleepy Moon, Gnome, Ice Cream Sundae, Monkey, Sunglasses, Fox Face, Toothbrush, Trophy Cup, Surfboard, Sled, Bat, Candy Corn, Christmas Stocking, Flower Wreath, Fireworks, Numbers 1 2 3, Hi!, Bow Tie, Envelope, Key.
- 40 more pages, from Openclipart (CC0, listed in `Tools/ColoringPages/sources.txt`): Horse, Zebra, Hippo, Crocodile, Parrot, Flamingo, Swan, Acorn, Sandwich, Cruise Ship, Bulldozer, Space Shuttle, Santa's Sleigh, Witch, Dreidel, Feather, Ocean Waves, Houseplant, Croissants, Plums, Peas, Walrus, Triceratops, Squirrel, Camel, Deer, Wolf, Llama, Donkey, Dragon, Pirate, Trumpet, Book, Seesaw, Suitcase, Ant, Bridge, Goat, Light Bulb, Shoes.
- Draw scenes: Meadow, Under the Sea, Outer Space, City, Farm, Garden, Night Sky.
- My Name: a page made from the artist's name in big letters.
- Holidays tab (opens first in the weeks before Halloween, Christmas, Valentine's Day and Easter, and on New Year's Day); New tab for pictures not tried yet.
- Find a picture by name (⌘F).
- Today's Picture banner and a color of the day (with the Color Hunter sticker). On Halloween, Christmas Day, Easter Sunday, Valentine's Day and New Year's Day, today's picture is the holiday's own page.
- Heart button on the coloring screen to add a favorite.
- Progress ring on unfinished pictures; page gallery shows when each drawing was colored.
- iPad: the picture's name at the top; tap to hear it.
- Two new background tunes: Bouncy and Music Box.
- Five more tunes: Lullaby (slow and rocking, for winding down), Sunny Day (bright and skipping), Rainy Day (soft notes falling like drops), Merry-Go-Round (a lilting waltz) and Birthday (the traditional birthday song).
- Evening look: from 7 pm to 6 am the app turns a night-sky blue, with a moon and twinkling stars in the library.
- Sticker book and Art Show use the artist's name ("Maya's Sticker Book", "Maya's Art Show").
- VoiceOver: each part of a picture is a labelled button ("Part 3, Blue"); double-tap fills it.

### For grown-ups

- An animated welcome on first launch: a coloring page draws itself and a flying brush paints it (a still picture with Reduce Motion). Then a grown-up taps Agree and Continue, with the Privacy Policy and Terms of Use linked above it, before anything else opens. It covers every window until accepted, and asks again if `LegalConsent.version` is raised after the documents change. Existing users see it once after updating.
- Privacy Policy, Terms of Use and Questions and Answers links in the grown-ups area, to the pages on the web.
- Sounds now start off, and the speaker button is gone from the picture library; a grown-up turns sounds and music on under Play sounds and Background music in this area.
- Open-Source Licenses page at the bottom of the grown-ups area (Lottie and SimpleToast, Apache License 2.0).
- What's New page.
- Daily coloring limit ("All done for today!"), alongside the break reminder.
- Shorter choices: a 10 or 20 minute break reminder and a 15 minute daily limit.
- Weekly coloring-time chart, days in a row, and favorite color.
- Choose Pictures: hide pages your family isn't ready for, one by one or a whole group at a time.
- Picture Book: every drawing in one PDF to print or share.
- Back up drawings and stickers to one file, and restore them on another device (restoring only adds).
- Recently Deleted: deleted drawings are kept for 30 days and can be brought back.
- Frames for pictures saved to Photos (Rainbow, Gold, Starry, Hearts, Flowers), with previews.
- Print sticker certificates and a sticker sheet.
- App icon colors (Pink, Mint, Sunny, Sky, Night).
- Music volume (Quiet, Normal, Loud) for the background tune.
- Lullaby in the evening: a switch that plays the Lullaby tune from 7 pm to 6 am, whatever tune is picked.
- Art Show speed (Fast, Normal, Slow): how long each drawing stays on screen.
- Paint tools on the left (for left-handed artists), bold lines (thicker outlines), magic colors and haptics switches.
- Siri and Shortcuts: today's picture, a surprise picture, a picture by name, keep coloring the last drawing, the sticker book, the Art Show.

### Notes for the release

- 29 November 2026: the app and widget build in Xcode 27.2, all 15 Xcode unit tests and 12 canvas tests pass (`node --test Tests/Canvas/canvas.test.mjs`), and every string catalog passes `Tools/check_localizations.py`. Xcode 27 had moved the Siri phrases to its new phrase-set format and marked their translations for review; the existing translations were carried over. The unused MijickPopups package was removed. Running on devices is still to do (see `RELEASE_AUDIT.md`).
- `public/privacy.html`, `support.html` and `terms.html` were rewritten for the new name and 1.6. They are published with GitHub Pages from the public repository github.com/sudoswisshub/mo-the-painter at https://sudoswisshub.github.io/mo-the-painter/ (privacy.html, support.html, terms.html). The grown-ups area links to all three. In App Store Connect, use these for the privacy policy and support URLs. The site also has a landing page (`public/index.html`) with screenshots in `public/images/`. To update the site, copy `public/` into that repository and push.
- Release metadata is now 1.6 (build 7) in both `project.yml` and the Xcode project. Confirm build 7 is unused in App Store Connect before uploading.
- New pages come from scripts in `Tools/ColoringPages/` (`scenes.py`, `patterns.py`, `halloween.py`, `winter.py`, `windmill.py`, `clock.py`, `trafficlight.py`, `icepop.py`, `sunflower.py`, `snowflake.py`, `caterpillar.py`, `rainyday.py`, `pencil.py`, `skateboard.py`, `birdhouse.py`, `taxi.py`, `mailbox.py`, `xylophone.py`, `starfish.py`, `trafficcone.py`, `friedegg.py`, `spider.py`, `leaf.py`, `garden.py`, `smoothie.py`, `pie.py`, `sandcastle.py`, `crayons.py`, `motorbike.py`, `igloo.py`, `flag.py`, `paintpot.py`, `dragonfly.py`, `telescope.py`, `hotchocolate.py`, `valentine.py`, `easterbasket.py`, `seahorse.py`, `mitten.py`, `boots.py`, `beachball.py`, `anchor.py`, `dinoegg.py`, `piano.py`, `pineapple.py`, `slide.py`, `candy.py`, `bubbles.py`, `daisy.py`, `icecreamtruck.py`, `night.py`, `beehive.py`, `lemon.py`, `tulip.py`, `camera.py`, `partyhat.py`, `cheese.py`, `compass.py`, `hammer.py`, `wizardhat.py`, `alien.py`, `avocado.py`, `ferriswheel.py`, `lunchbox.py`, `backpack.py`, `soccerball.py`, `teapot.py`, `parachute.py`, `crescent.py`, `gnome.py`, `sundae.py`, `monkey.py`, `sunglasses.py`, `foxface.py`, `toothbrush.py`, `trophycup.py`, `surfboard.py`, `sled.py`, `bat.py`, `candycorn.py`, `stocking.py`, `wreath.py`, `fireworks.py`, `numbers.py`, `hi.py`, `bowtie.py`, `envelope.py`, `key.py`); app icon colors from `Tools/AppIcons/variants.py`. Re-run `thumbnails.py` after changing a page.
- Siri phrases are checked by Xcode during a full build; look for App Intents warnings.
- Verified so far by typechecking, by running the drawing page's code in a browser, and by rendering samples on a Mac. Not yet run on a device or simulator.
- The pages made after the first batch were checked by looking at each SVG as rendered on a Mac, and the Swift code by typechecking with `swiftc -typecheck`. Nothing has been built in Xcode or run on a device or simulator, so tapping a part to fill it, the thumbnails, the stamps and the new stickers are all unseen in the app.
- Each new page's SVG has four hand-written entries in `ColorBuddySwift.xcodeproj/project.pbxproj` (ids start `5A1C4E8B7A1D4E2F9C3B4B`). `plutil -lint` passes, `xcodebuild -list` reads the project, and a check against the folder shows every SVG is in the Resources build phase. A full build has still not been run.
- Translations for the new picture, stamp, sticker and setting names were written without a native speaker. Have them checked before release.
- The tunes (Lullaby, Sunny Day, Rainy Day, Merry-Go-Round, Birthday) were composed in code and never listened to.
