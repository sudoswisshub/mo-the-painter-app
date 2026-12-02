# App Store Connect: Mo the Painter 1.0 (9)

Everything to paste into App Store Connect. Character counts are within Apple's limits.

## Listing

| Field | Value |
| --- | --- |
| Name (14/30) | Mo the Painter |
| Subtitle (27/30) | Coloring fun for the family |
| Promotional text (128/170) | Over 200 pictures to color, glitter paints, stickers to collect and scenes that come alive. No ads, no accounts and no tracking. |
| Keywords (95/100 bytes) | `drawing,paint,crayon,art,stickers,puzzle,painting,pages,book,relax,creative,doodle,color,sketch` |
| Support URL | https://sudoswisshub.github.io/mo-the-painter/support.html |
| Marketing URL | https://sudoswisshub.github.io/mo-the-painter/ |
| Privacy Policy URL | https://sudoswisshub.github.io/mo-the-painter/privacy.html |
| Copyright | 2026 Alice Turcanu |
| Version / build | 1.0 / 9 |

If "Mo the Painter" is already taken in the App Store, App Store Connect says so when you save the name. Pick a variant there. The Home Screen name stays "Mo" and Siri answers to both.

## Description (2554/4000)

```text
Mo the Painter is a calm, colorful coloring book for the whole family.

Tap a part of a picture to fill it, or draw and paint freely. Big, friendly buttons make it easy for everyone, and everything you make is saved automatically.

WHAT'S INSIDE
• More than 200 pictures: animals, vehicles, food, holidays and seasons, scenes to draw on, and a page made from the artist's own name
• Eleven brushes: marker, crayon, neon, dotted, magic, spray, watercolor, highlighter, chalk, dashed and sparkle
• Glitter, stripes, stars and rainbow paints, plus a color-mixing bowl
• Stamps, including ABC and 123 stamps that say each letter and number aloud
• Color by number, drag to fill, and Kaleidoscope and Snowflake mirror drawing
• A Sticker Book with 35 stickers to earn, new stamps to unlock and certificates to print
• Color World, where finished pictures come alive in a scene of their own
• Picture Puzzle: turn a finished drawing into a 4, 9 or 16 piece jigsaw
• Art Show slideshow, a color of the day and a picture of the day
• A Fridge Door widget that shows your family's newest pictures
• Apple Pencil support, VoiceOver support and a calm night-sky look in the evening

FREE AND MO UNLIMITED
Start five new pictures every week for free. After the fifth, coloring is locked until Monday, saved pictures included. They can still be viewed, shared, printed and backed up. Mo Unlimited, an optional monthly or yearly subscription in the grown-ups area, removes the weekly limit and can be shared with your family. The yearly plan starts with a 3-day free trial for new subscribers. It renews automatically unless it is canceled at least 24 hours before the end of the current period. Manage or cancel it in your App Store account settings.

Terms of Use: https://sudoswisshub.github.io/mo-the-painter/terms.html
EULA (Apple): https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
Privacy Policy: https://sudoswisshub.github.io/mo-the-painter/privacy.html

FOR GROWN-UPS
A parent area, protected by a simple multiplication question, lets you:
• Set a daily coloring limit and break reminders
• See weekly coloring time
• Choose which pictures to show
• Back up and restore drawings
• Make a picture book PDF, and print pages and certificates
• Scan a paper drawing and turn it into a coloring page, all on the device

Color Catcher, Talking Pictures and Color Together are off until a grown-up turns them on.

PRIVACY
No ads. No accounts. No analytics. No tracking. Drawings, names and recordings stay on your device.

Available in 19 languages.
```

## What's New

Leave it out: 1.0 is the first version, so App Store Connect has no What's New field for it.

## Other languages

Subtitle, promotional text, keywords, subscription names and description for the other 19 App Store languages
(the app's 18 translations, with Spanish twice: Spain and Mexico) are in `AppStore/Listings/`, one file per
language. None has had a native-speaker review: have one read each before release. The support, privacy and
terms pages are in English only.

## Header and search images

Each language has a product page header (3840 x 1646) and a search results image (3840 x 2560) in
`AppStore/<folder>/header/`. They are artwork only, with no device or frame. To make them again:
`python3 Tools/AppStoreScreenshots/header.py all`. The taglines in that script are the App Store subtitles.

## Categories and ratings

- **Primary category:** Games, or Education. Choose the one you prefer; the Kids category is chosen separately below.
- **Kids Category:** age band 5 and under (or 6 to 8). The app has no ads, no analytics, no third-party tracking. Its only purchases are the Mo Unlimited subscriptions, behind the grown-ups' question. Links that leave the app (Privacy Policy, Terms of Use, Questions and Answers, Contact Support) are in the grown-ups area, behind the multiplication question. The two policies are also linked from the first-launch welcome, behind the same question.
- **Age rating questionnaire:** answer "None" to every content question, and "No" to Shared Location and to Dating and Relationships. No unrestricted web access, no user-generated content shared with others, no gambling. The grown-ups area has parental controls (daily limit, choose pictures).
- **Price:** free, with Mo Unlimited (monthly CHF 5, yearly CHF 40 with a 3-day free trial).

## App Privacy ("nutrition label")

- **Data collection:** select **Data Not Collected**. The app has no accounts, no analytics and no network services of its own. Its privacy manifest declares no tracking and no collected data types.
- **Tracking:** No.
- Color Together uses Apple's SharePlay between people on a FaceTime call; nothing goes to your servers, because the app has none.

## Export compliance

`ITSAppUsesNonExemptEncryption` is `false` in the app, so no encryption questions will appear.

## App Review notes (paste into "Notes")

```text
Mo the Painter is a coloring app for the whole family. It collects no data and has no accounts or ads. Five new pictures can be started each week for free. After the fifth, coloring is locked until Monday, saved pictures included (they can still be viewed, shared and printed); the Santa Calendar picture of the day can be started once a day in December. Restore is on the plans screen. The optional Mo Unlimited subscription (monthly or yearly; the yearly plan has a 3-day free trial) removes that limit; it is offered only behind the grown-ups' multiplication question, in the grown-ups area or from the Grown-ups button on the weekly limit screen.

First launch: a welcome screen asks a grown-up to accept the Privacy Policy and Terms of Use (tap Agree and Continue). The two links there open in the browser, so they ask the multiplication question first.

Grown-ups area: tap the gear button at the top right of the picture library and answer the multiplication question that appears (for example, "What is 5 x 5?" is 25). The area contains the settings, the privacy policy, terms and support links.

Features that use the camera or microphone are off by default and are turned on only in the grown-ups area:
- Color Catcher (camera) reads the color of one spot; nothing is saved or sent.
- Talking Pictures (microphone) records up to 15 seconds about a finished picture; recordings stay on the device.
- Scan My Drawing (camera or photo picker) turns a paper drawing into a coloring page on the device.
- Color Together uses SharePlay during a FaceTime call.

To see finished-picture features such as Color World, the Sticker Book and Picture Puzzle, color a few spots of any picture and tap the checkmark (Done). Saving to Photos needs permission to add photos.

Seasonal feature: from December 1 to 26 (by the device date) the library shows the Santa Edition: an evergreen theme with falling snow, and a Santa's Calendar card that opens 24 doors, one picture per day. A grown-up can turn it off in the grown-ups area. Outside those dates it is not shown; set the device date to a day in December to see it.

Home Screen widget "Fridge Door" shows the newest finished pictures. Siri shortcuts: color the picture of the day, keep coloring, start the Art Show.
```

## Capabilities to enable on the App IDs

- App Group `group.com.alice.turcanu.ColorBuddySwift` on both the app and the widget (`com.alice.turcanu.ColorBuddySwift` and `com.alice.turcanu.ColorBuddySwift.Widget`)
- Group Activities (SharePlay) on the app

## Screenshots

Four per device size, in each of the 19 languages the app is translated into. The files to upload are in
`AppStore/<folder>/framed/<device>/`. They are PNGs at the sizes below, with no transparency.

| Device | Subfolder | Size |
| --- | --- | --- |
| iPhone 6.9-inch (iPhone 17 Pro Max) | `iPhone-6.9/` | 1320 x 2868 |
| iPhone with Dynamic Island, medium (required) | `iPhone-6.3/` | 1206 x 2622 |
| iPad 13-inch (iPad Pro 13-inch M5) | `iPad-13/` | 2064 x 2752 |
| iPhone Duo, inner display | `iPhone-Duo/` | 2007 x 2853 |

1. `01-vehicle.png`: "200+ pictures to color", the hot air balloon
2. `02-coloring.png`: "Tap a part, fill it in!", the cat
3. `03-palette.png`: "Glitter, patterns & rainbow paint", the color picker
4. `04-celebration.png`: "35 stickers to earn", the celebration with new stickers

Upload them in this order: the rainbow and hills run on from one image to the next.

| App Store Connect language | Folder | | App Store Connect language | Folder |
| --- | --- | --- | --- | --- |
| English (U.S.) | `AppStore/EN/` | | Korean | `AppStore/ko/` |
| Arabic | `AppStore/ar/` | | Dutch | `AppStore/nl/` |
| German | `AppStore/de/` | | Polish | `AppStore/pl/` |
| Spanish (Spain; also Mexico) | `AppStore/es/` | | Portuguese (Brazil) | `AppStore/pt-BR/` |
| French | `AppStore/fr/` | | Romanian | `AppStore/ro/` |
| Hindi | `AppStore/hi/` | | Russian | `AppStore/ru/` |
| Indonesian | `AppStore/id/` | | Turkish | `AppStore/tr/` |
| Italian | `AppStore/it/` | | Vietnamese | `AppStore/vi/` |
| Japanese | `AppStore/ja/` | | Chinese (Simplified) | `AppStore/zh-Hans/` |
| | | | Chinese (Traditional) | `AppStore/zh-Hant/` |

Each language's screenshots show the app itself in that language, and the headlines are translated. The
headlines are my own translations, using the app's own wording where it has it, and no native speaker has
read them. Have one read each language before upload. A language without its own screenshots uses the
English ones, so the other session's metadata for de-DE, es-ES, fr-FR, it, ja, pt-BR, ro and zh-Hans in
`AppStore/Listings/` can point at the same folders.

The plain simulator screenshots the images are made from are in `AppStore/<folder>/iPhone-6.9/`, `iPad-13/` and
`iPhone-Duo/`, next to `framed/`.

The screenshot App Review sees for both subscriptions is `AppStore/subscription-review/plans-screen.png`
(the plans screen with `Mo.storekit`: only the yearly plan has the trial).

To make them again, see `Tools/AppStoreScreenshots/`: `capture/README.md` takes the plain screenshots in
every language by itself (about 20 minutes), `collect.py` picks the frames and `compose.py all` designs them.
After changing a headline in `compose.py`, only the last step is needed: `python3 Tools/AppStoreScreenshots/compose.py all`.

Before uploading:

- Apple's screenshot specifications (read 2 December 2026) require the medium Dynamic Island iPhone size and the 13-inch iPad. iPhone Duo screenshots become required in April 2027. `compose.py` makes the medium size from each 6.9-inch image, so there are no plain screenshots for it.
- The pictures come out of the device and the frame is drawn. Apple's marketing guidelines ask for Apple's own bezels with nothing over them; they don't say whether that covers App Store screenshots.
- The headlines state numbers. Count the pages the app offers, not the SVG files: retired pages keep theirs.
- The celebration card says "2 stickers" in the translated screenshots and "1 sticker" in the English one, because the English set was captured earlier.
