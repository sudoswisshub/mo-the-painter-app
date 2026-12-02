# Mo the Painter

A calm, joyful coloring app for the whole family on iPhone and iPad, written in SwiftUI. More than 230 pictures, 11 brushes, stickers and stamps, and no ads, accounts or tracking. Everything stays on the device.

Website: https://sudoswisshub.github.io/mo-the-painter/

## Building

Requires Xcode 27 or later.

1. Open `ColorBuddySwift.xcodeproj`. Swift packages (Lottie, SimpleToast) resolve automatically.
2. Choose the `ColorBuddySwift` scheme and an iOS Simulator, then run.
3. To run on a device, set your own development team and bundle identifiers, and enable the App Group and Group Activities capabilities. See `RELEASE_AUDIT.md`.

The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen).

## Tests

```sh
node --test Tests/Canvas/canvas.test.mjs
xcodebuild test -project ColorBuddySwift.xcodeproj -scheme ColorBuddySwift \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max'
python3 Tools/check_localizations.py ColorBuddySwift/*.xcstrings
```

## Layout

- `ColorBuddySwift/`: the app (SwiftUI views, the drawing canvas in `Canvas/`, string catalogs for nine languages)
- `ColorBuddyWidget/`: the Fridge Door widget
- `Tools/`: scripts that generate coloring pages and thumbnails
- `public/`: the website

## Credits

Many coloring pages are adapted from public-domain (CC0) drawings on [Openclipart](https://openclipart.org); see `ThirdPartySVG/`. The app uses [Lottie](https://github.com/airbnb/lottie-ios) and [SimpleToast](https://github.com/sanzaru/SimpleToast) under the Apache License 2.0.

## License

Copyright 2026 Alice Turcanu. All rights reserved. The source is published for reference; no license to reuse it is granted.
