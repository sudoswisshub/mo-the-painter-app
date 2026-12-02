import SwiftUI
import WidgetKit

/// Fridge Door: the artist's newest finished pictures, stuck to the Home Screen like a fridge door.
/// A different one comes to the front every hour. In StandBy it makes a bedside picture frame.
@main
struct ColorBuddyWidgets: WidgetBundle {
    var body: some Widget {
        FridgeDoorWidget()
    }
}

struct FridgeDoorWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FridgeDoor", provider: FridgeProvider()) { entry in
            FridgeDoorView(entry: entry)
                .containerBackground(for: .widget) { FridgeDoorView.door }
        }
        .configurationDisplayName("Fridge Door")
        .description("Your family's newest pictures, stuck on the fridge.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct FridgePicture: Identifiable {
    let id: String
    let image: UIImage
    let title: String
}

struct FridgeEntry: TimelineEntry {
    let date: Date
    let pictures: [FridgePicture]
    /// Which picture is at the front; moves on by one each hour.
    let turn: Int

    /// The pictures to show, starting from this hour's.
    func showing(_ count: Int) -> [FridgePicture] {
        guard !pictures.isEmpty else { return [] }
        return (0..<min(count, pictures.count)).map { pictures[(turn + $0) % pictures.count] }
    }
}

/// Reads what the app wrote to the shared folder (see FridgeDoor in the app).
enum FridgeShelf {
    static let groupID = "group.com.alice.turcanu.ColorBuddySwift"

    static func load() -> [FridgePicture] {
        guard let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)?
                .appending(path: "Fridge", directoryHint: .isDirectory),
              let data = try? Data(contentsOf: folder.appending(path: "shelf.json")),
              let items = try? JSONSerialization.jsonObject(with: data) as? [[String: String]] else { return [] }
        return items.compactMap { item in
            guard let file = item["file"],
                  let image = UIImage(contentsOfFile: folder.appending(path: file).path) else { return nil }
            return FridgePicture(id: file, image: image, title: item["title"] ?? "")
        }
    }
}

struct FridgeProvider: TimelineProvider {
    func placeholder(in context: Context) -> FridgeEntry {
        FridgeEntry(date: .now, pictures: [], turn: 0)
    }

    func getSnapshot(in context: Context, completion: @escaping (FridgeEntry) -> Void) {
        completion(FridgeEntry(date: .now, pictures: FridgeShelf.load(), turn: 0))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FridgeEntry>) -> Void) {
        let pictures = FridgeShelf.load()
        let start = Calendar.current.dateInterval(of: .hour, for: .now)?.start ?? .now
        let entries = (0..<max(pictures.count, 1)).map { hour in
            FridgeEntry(date: start.addingTimeInterval(Double(hour) * 3600), pictures: pictures, turn: hour)
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct FridgeDoorView: View {
    let entry: FridgeEntry
    @Environment(\.widgetFamily) private var family

    static let door = LinearGradient(
        colors: [Color(red: 0.93, green: 0.97, blue: 0.96), Color(red: 0.80, green: 0.90, blue: 0.89)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    private static let magnets: [Color] = [
        Color(red: 0.94, green: 0.24, blue: 0.22), Color(red: 0.24, green: 0.48, blue: 0.96),
        Color(red: 1.00, green: 0.82, blue: 0.25), Color(red: 0.25, green: 0.75, blue: 0.40),
    ]

    private var count: Int {
        switch family {
        case .systemMedium: 2
        case .systemLarge: 4
        default: 1
        }
    }

    var body: some View {
        let pictures = entry.showing(count)

        if pictures.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "paintpalette.fill")
                    .font(.system(size: family == .systemSmall ? 30 : 38))
                    .foregroundStyle(Color(red: 0.44, green: 0.47, blue: 0.74))
                Text("Finish a picture to put it on the fridge!")
                    .font(.system(.footnote, design: .rounded).weight(.bold))
                    .foregroundStyle(Color(red: 0.30, green: 0.32, blue: 0.50))
                    .multilineTextAlignment(.center)
            }
            .padding()
        } else if family == .systemLarge {
            Grid(horizontalSpacing: 10, verticalSpacing: 14) {
                GridRow {
                    paper(pictures[safe: 0], index: 0)
                    paper(pictures[safe: 1], index: 1)
                }
                GridRow {
                    paper(pictures[safe: 2], index: 2)
                    paper(pictures[safe: 3], index: 3)
                }
            }
            .padding(16)
        } else {
            HStack(spacing: 12) {
                ForEach(Array(pictures.enumerated()), id: \.element.id) { index, picture in
                    paper(picture, index: index)
                }
            }
            .padding(family == .systemSmall ? 14 : 16)
        }
    }

    /// One picture on white paper, held up by a round magnet, a little crooked like the real thing.
    @ViewBuilder
    private func paper(_ picture: FridgePicture?, index: Int) -> some View {
        if let picture {
            Image(uiImage: picture.image)
                .resizable()
                .fullColorWhenTinted()
                .scaledToFit()
                .padding(4)
                .background(.white)
                .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
                .overlay(alignment: .top) {
                    Circle()
                        .fill(Self.magnets[(entry.turn + index) % Self.magnets.count].gradient)
                        .frame(width: 16, height: 16)
                        .shadow(color: .black.opacity(0.25), radius: 1, y: 1)
                        .offset(y: -6)
                }
                .rotationEffect(.degrees(index.isMultiple(of: 2) ? -3 : 2.5))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityLabel(picture.title.isEmpty ? Text("A picture") : Text(verbatim: picture.title))
        } else {
            Color.clear
        }
    }
}

private extension Image {
    /// Tinted Home Screens (iOS 18 and later) would wash an artist's drawing out; keep its colors.
    @ViewBuilder
    func fullColorWhenTinted() -> some View {
        if #available(iOS 18.0, *) {
            widgetAccentedRenderingMode(.fullColor)
        } else {
            self
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
