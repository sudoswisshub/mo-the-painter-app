import SwiftUI

/// What this update adds, for grown-ups. The grown-ups button shows a dot until it has been opened.
/// When shipping the next update, replace the entries and bump `edition`.
struct WhatsNewView: View {
    struct Entry: Identifiable {
        let symbol: String
        let title: String
        let detail: String
        var id: String { symbol + title }
    }

    static let edition = "1.6"
    static let seenKey = "ColorBuddySwift.whatsNewSeen"

    static var isUnseen: Bool {
        UserDefaults.standard.string(forKey: seenKey) != edition
    }

    static let entries: [Entry] = [
        Entry(symbol: "globe.europe.africa.fill", title: String(localized: "Color World"), detail: String(localized: "Finished pictures come alive in My Art: fish swim, cars drive, animals walk and birds fly. Tap one to make it jump.")),
        Entry(symbol: "doc.viewfinder", title: String(localized: "Scan My Drawing"), detail: String(localized: "Scan your child's drawing on paper and it becomes a page to color in the app, with parts to fill.")),
        Entry(symbol: "shareplay", title: String(localized: "Color Together"), detail: String(localized: "On a FaceTime call, color the same picture with family at the same time using SharePlay. Turn it on below.")),
        Entry(symbol: "camera.fill", title: String(localized: "Color Catcher"), detail: String(localized: "Point the camera at a toy or a leaf and catch its color for the palette. Turn it on below; nothing is saved.")),
        Entry(symbol: "mic.fill", title: String(localized: "Talking Pictures"), detail: String(localized: "Your child can record a few words about a finished picture, heard again in the Art Show and Color World.")),
        Entry(symbol: "puzzlepiece.fill", title: String(localized: "Picture Puzzle"), detail: String(localized: "Play any finished picture as a 4, 9 or 16 piece jigsaw.")),
        Entry(symbol: "rectangle.on.rectangle", title: String(localized: "Fridge Door widget"), detail: String(localized: "Put your child's newest pictures on the Home Screen, or on an iPhone in StandBy at night.")),
        Entry(symbol: "star.square.on.square.fill", title: String(localized: "Sticker Book"), detail: String(localized: "Finishing pictures earns stickers, and some unlock new stamps. You can print a certificate for any of them.")),
        Entry(symbol: "wand.and.rays", title: String(localized: "Magic colors"), detail: String(localized: "A wand on the coloring screen colors every part that's still white. One undo takes it back.")),
        Entry(symbol: "number", title: String(localized: "Color by number"), detail: String(localized: "Turn it on in the palette: each part shows the number of the color it asks for, and the number goes away once it's colored right.")),
        Entry(symbol: "snowflake", title: String(localized: "Kaleidoscope and Snowflake"), detail: String(localized: "Tap Mirror again for strokes copied into all four corners, or six times around the middle like a snowflake.")),
        Entry(symbol: "hand.draw.fill", title: String(localized: "Drag to fill"), detail: String(localized: "With the paint bucket, drag across the picture to fill every part along the way.")),
        Entry(symbol: "drop.fill", title: String(localized: "Mix colors"), detail: String(localized: "Pour two paints into the mixing bowl in the palette: blue and yellow make green, like real paint.")),
        Entry(symbol: "paintbrush.pointed.fill", title: String(localized: "New brushes and patterns"), detail: String(localized: "A soft watercolor brush, and a checkerboard pattern for fills and brushes.")),
        Entry(symbol: "sparkles", title: String(localized: "New pictures"), detail: String(localized: "Halloween and winter pages, a stained glass window, a patchwork quilt, and five scenes to draw on.")),
        Entry(symbol: "externaldrive.fill", title: String(localized: "Back up drawings"), detail: String(localized: "Save every drawing and sticker to one file, and restore it on a new iPad or iPhone.")),
        Entry(symbol: "book.closed.fill", title: String(localized: "Picture Book"), detail: String(localized: "In Share Pictures, turn every drawing into one PDF to print or send to family.")),
        Entry(symbol: "photo.artframe", title: String(localized: "Frames"), detail: String(localized: "Pictures saved to Photos can get a rainbow, gold or starry frame.")),
        Entry(symbol: "checklist", title: String(localized: "Choose Pictures"), detail: String(localized: "Hide pictures your child isn't ready for. They disappear everywhere a child can find pages.")),
        Entry(symbol: "hourglass", title: String(localized: "Daily limit"), detail: String(localized: "Next to the break reminder, set how long your child can color each day.")),
        Entry(symbol: "chart.bar.fill", title: String(localized: "Coloring time"), detail: String(localized: "See how long your child colored each day this week.")),
        Entry(symbol: "textformat", title: String(localized: "My Name"), detail: String(localized: "Set your child's name under Saved pictures, and the Draw group gets a page with it in big letters to color.")),
        Entry(symbol: "magnifyingglass", title: String(localized: "Find a picture"), detail: String(localized: "Search the library by name, or press Command-F on a keyboard.")),
        Entry(symbol: "textformat.abc", title: String(localized: "ABC and 123 stamps"), detail: String(localized: "Stamp letters (your child's name, once it's set) or count from 1 to 10, and hear each one said aloud.")),
        Entry(symbol: "heart.fill", title: String(localized: "Favorites while coloring"), detail: String(localized: "A heart on the coloring screen adds the picture to Favorites, and a New tab gathers every picture not tried yet.")),
        Entry(symbol: "mic.fill", title: String(localized: "Siri and Shortcuts"), detail: String(localized: "Ask Siri for today's picture, a surprise, or a picture by name.")),
        Entry(symbol: "app.badge.fill", title: String(localized: "App icon colors"), detail: String(localized: "Pick a color for Mo the Painter's Home Screen icon.")),
        Entry(symbol: "music.note", title: String(localized: "More music"), detail: String(localized: "Two new tunes to color along to: Bouncy and Music Box.")),
        Entry(symbol: "highlighter", title: String(localized: "Even more to play with"), detail: String(localized: "A highlighter brush, a diamonds pattern, a lullaby tune, and ladybug, balloon, umbrella and house stamps.")),
        Entry(symbol: "slider.horizontal.3", title: String(localized: "More for grown-ups to tune"), detail: String(localized: "Choose how loud the background music is, how long each drawing stays up in the Art Show, and the Sunny Day tune.")),
        Entry(symbol: "paintbrush.fill", title: String(localized: "More pictures to color"), detail: String(localized: "A windmill, a clock, a sunflower, a snowflake, a taxi, a xylophone and many more.")),
        Entry(symbol: "medal.fill", title: String(localized: "More stickers"), detail: String(localized: "Art Legend for finishing 50 pictures, Early Bird for finishing one before 9 in the morning, and Weekend Fun for finishing one on a Saturday or Sunday. Each comes with a new stamp.")),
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
        .navigationTitle("What's New in Mo the Painter")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { UserDefaults.standard.set(Self.edition, forKey: Self.seenKey) }
    }
}
