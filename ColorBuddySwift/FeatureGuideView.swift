import SwiftUI

/// What the app can do, for grown-ups.
struct FeatureGuideView: View {
    struct Entry: Identifiable {
        let symbol: String
        let title: String
        let detail: String
        var id: String { symbol + title }
    }

    static let entries: [Entry] = [
        Entry(symbol: "gift.fill", title: String(localized: "Santa Edition"), detail: String(localized: "In December: Christmas pictures, a calendar with a picture behind every door, falling snow, a sticker and a Santa app icon. Turn it off in the grown-ups area if you like.")),
        Entry(symbol: "globe.europe.africa.fill", title: String(localized: "Color World"), detail: String(localized: "Finished pictures come alive in My Art: fish swim, cars drive, animals walk and birds fly. Tap one to make it jump.")),
        Entry(symbol: "doc.viewfinder", title: String(localized: "Scan My Drawing"), detail: String(localized: "Scan a drawing on paper and it becomes a page to color in the app, with parts to fill.")),
        Entry(symbol: "shareplay", title: String(localized: "Color Together"), detail: String(localized: "On a FaceTime call, color the same picture with family at the same time using SharePlay. Turn it on below.")),
        Entry(symbol: "camera.fill", title: String(localized: "Color Catcher"), detail: String(localized: "Point the camera at a toy or a leaf and catch its color for the palette. Turn it on below; nothing is saved.")),
        Entry(symbol: "mic.fill", title: String(localized: "Talking Pictures"), detail: String(localized: "Record a few words about a finished picture and hear them again in the Art Show and Color World.")),
        Entry(symbol: "puzzlepiece.fill", title: String(localized: "Picture Puzzle"), detail: String(localized: "Play any finished picture as a 4, 9 or 16 piece jigsaw.")),
        Entry(symbol: "rectangle.on.rectangle", title: String(localized: "Fridge Door widget"), detail: String(localized: "Put your family's newest pictures on the Home Screen, or on an iPhone in StandBy at night.")),
        Entry(symbol: "star.square.on.square.fill", title: String(localized: "Sticker Book"), detail: String(localized: "Finishing pictures earns stickers, and some unlock new stamps. You can print a certificate for any of them.")),
        Entry(symbol: "wand.and.rays", title: String(localized: "Magic colors"), detail: String(localized: "A wand on the coloring screen colors every part that's still white. One undo takes it back.")),
        Entry(symbol: "number", title: String(localized: "Color by number"), detail: String(localized: "Turn it on in the palette: each part shows the number of the color it asks for, and the number goes away once it's colored right.")),
        Entry(symbol: "snowflake", title: String(localized: "Kaleidoscope and Snowflake"), detail: String(localized: "Tap Mirror again for strokes copied into all four corners, or six times around the middle like a snowflake.")),
        Entry(symbol: "hand.draw.fill", title: String(localized: "Drag to fill"), detail: String(localized: "With the paint bucket, drag across the picture to fill every part along the way.")),
        Entry(symbol: "drop.fill", title: String(localized: "Mix colors"), detail: String(localized: "Pour two paints into the mixing bowl in the palette: blue and yellow make green, like real paint.")),
        Entry(symbol: "externaldrive.fill", title: String(localized: "Back up drawings"), detail: String(localized: "Save every drawing and sticker to one file, and restore it on a new iPad or iPhone.")),
        Entry(symbol: "book.closed.fill", title: String(localized: "Picture Book"), detail: String(localized: "In Share Pictures, turn every drawing into one PDF to print or send to family.")),
        Entry(symbol: "photo.artframe", title: String(localized: "Frames"), detail: String(localized: "Pictures saved to Photos can get a rainbow, gold or starry frame.")),
        Entry(symbol: "checklist", title: String(localized: "Choose Pictures"), detail: String(localized: "Hide pictures your family isn't ready for. They disappear everywhere pages can be found.")),
        Entry(symbol: "hourglass", title: String(localized: "Daily limit"), detail: String(localized: "Next to the break reminder, set a daily coloring time limit.")),
        Entry(symbol: "chart.bar.fill", title: String(localized: "Coloring time"), detail: String(localized: "See how much time was spent coloring each day this week.")),
        Entry(symbol: "textformat", title: String(localized: "My Name"), detail: String(localized: "Set the artist's name under Saved pictures, and the Draw group gets a page with it in big letters to color.")),
        Entry(symbol: "magnifyingglass", title: String(localized: "Find a picture"), detail: String(localized: "Search the library by name, or press Command-F on a keyboard.")),
        Entry(symbol: "textformat.abc", title: String(localized: "ABC and 123 stamps"), detail: String(localized: "Stamp letters (the artist's name, once it's set) or count from 1 to 10, and hear each one said aloud.")),
        Entry(symbol: "heart.fill", title: String(localized: "Favorites while coloring"), detail: String(localized: "A heart on the coloring screen adds the picture to Favorites, and a New tab gathers every picture not tried yet.")),
        Entry(symbol: "mic.fill", title: String(localized: "Siri and Shortcuts"), detail: String(localized: "Ask Siri for today's picture, a surprise, or a picture by name.")),
        Entry(symbol: "app.badge.fill", title: String(localized: "App icon colors"), detail: String(localized: "Pick a color for Mo the Painter's Home Screen icon.")),
    ]

    var body: some View {
        List {
            ForEach(Self.entries) { entry in
                HStack(alignment: .top, spacing: 14) {
                    Image(systemName: entry.symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(Color.appLavender, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(entry.title)
                            .font(.headline)
                        Text(entry.detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
                .accessibilityElement(children: .combine)
            }
        }
        .navigationTitle("What Mo Can Do")
        .navigationBarTitleDisplayMode(.inline)
    }
}
