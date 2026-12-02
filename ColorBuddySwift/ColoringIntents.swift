import AppIntents
import Observation
import SwiftUI

/// Pages asked for from outside the app (Siri, Shortcuts, Spotlight), waiting for a window to open them.
/// A window that is showing a drawing leaves the request for when the artist is back in the library,
/// so a voice request never pulls a picture away mid-stroke.
@MainActor
@Observable
final class ExternalPageRequests {
    static let shared = ExternalPageRequests()

    private(set) var pending: ColoringPage?
    /// Siri or Shortcuts asked for the sticker book; the library opens it when it's on screen.
    var stickerBookRequested = false
    /// Siri or Shortcuts asked for the Art Show.
    var artShowRequested = false
    /// Siri or Shortcuts asked to keep coloring the last drawing.
    var keepColoringRequested = false
    private init() {}

    func request(_ page: ColoringPage) {
        pending = page
    }

    /// The first window free to open it takes it, so two windows never both open the same page.
    func take() -> ColoringPage? {
        defer { pending = nil }
        return pending
    }
}

extension ColoringPage {
    /// A page for Surprise me: the page of the day until it has been colored, then any page not started
    /// yet, then any page at all. Pages for drawing (the blank page and scenes) aren't much of a surprise.
    @MainActor
    static func surprisePick(in store: ArtworkStore) -> ColoringPage? {
        let hidden = HiddenPages.current
        let pages = allCases.filter { !$0.isForDrawing && $0.isAvailable && !hidden.contains($0) }
        let fresh = pages.filter { !store.isStarted($0) }
        let today = pageOfTheDay()
        if fresh.contains(today) { return today }
        return (fresh.isEmpty ? pages : fresh).randomElement()
    }
}

/// A coloring page as Siri and Shortcuts see it.
struct ColoringPageEntity: AppEntity {
    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Picture")
    static var defaultQuery = ColoringPageQuery()

    let id: String

    var page: ColoringPage? { ColoringPage(rawValue: id) }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(page?.title ?? id)")
    }

    init(_ page: ColoringPage) {
        id = page.rawValue
    }
}

struct ColoringPageQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [ColoringPageEntity] {
        identifiers.compactMap(ColoringPage.init(rawValue:)).map(ColoringPageEntity.init)
    }

    /// Matches the page names in the device's language, so "dino" finds the Dinosaur.
    func entities(matching string: String) async throws -> [ColoringPageEntity] {
        let query = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return try await suggestedEntities() }
        // The hidden list is read once, not once per page.
        let hidden = HiddenPages.current
        return ColoringPage.allCases
            .filter { !hidden.contains($0) && $0.isAvailable && $0.title.localizedStandardContains(query) }
            .map(ColoringPageEntity.init)
    }

    func suggestedEntities() async throws -> [ColoringPageEntity] {
        let hidden = HiddenPages.current
        return ColoringPage.allCases.filter { !hidden.contains($0) && $0.isAvailable }.map(ColoringPageEntity.init)
    }
}

struct OpenColoringPageIntent: AppIntent {
    static var title: LocalizedStringResource = "Color a Picture"
    static var description = IntentDescription("Opens a picture in Mo the Painter, ready to color.")
    static var openAppWhenRun = true

    @Parameter(title: "Picture")
    var picture: ColoringPageEntity

    static var parameterSummary: some ParameterSummary {
        Summary("Color \(\.$picture)")
    }

    init() {}

    init(page: ColoringPage) {
        picture = ColoringPageEntity(page)
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        // A page a grown-up hid stays hidden, even when asked for by name.
        if let page = picture.page, !page.isHidden {
            ExternalPageRequests.shared.request(page)
        }
        return .result()
    }
}

struct ColorPageOfTheDayIntent: AppIntent {
    static var title: LocalizedStringResource = "Color the Picture of the Day"
    static var description = IntentDescription("Opens today's picture in Mo the Painter. There is a new one every day.")
    static var openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        ExternalPageRequests.shared.request(ColoringPage.pageOfTheDay())
        return .result()
    }
}

struct ColorSurprisePictureIntent: AppIntent {
    static var title: LocalizedStringResource = "Color a Surprise Picture"
    static var description = IntentDescription("Opens a picture that hasn't been colored yet.")
    static var openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        if let page = ColoringPage.surprisePick(in: ArtworkStore.shared) {
            ExternalPageRequests.shared.request(page)
        }
        return .result()
    }
}

struct OpenStickerBookIntent: AppIntent {
    static var title: LocalizedStringResource = "Open the Sticker Book"
    static var description = IntentDescription("Shows the stickers earned in Mo the Painter.")
    static var openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        ExternalPageRequests.shared.stickerBookRequested = true
        return .result()
    }
}

struct KeepColoringIntent: AppIntent {
    static var title: LocalizedStringResource = "Keep Coloring"
    static var description = IntentDescription("Goes back to the last drawing you were coloring in Mo the Painter.")
    static var openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        ExternalPageRequests.shared.keepColoringRequested = true
        return .result()
    }
}

struct StartArtShowIntent: AppIntent {
    static var title: LocalizedStringResource = "Start the Art Show"
    static var description = IntentDescription("Plays a slideshow of your family's drawings in Mo the Painter.")
    static var openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        ExternalPageRequests.shared.artShowRequested = true
        return .result()
    }
}

/// Ready-made Siri phrases, also offered in Spotlight and the Shortcuts app without any setup.
struct ColorBuddyShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ColorPageOfTheDayIntent(),
            phrases: [
                "Color the picture of the day in \(.applicationName)",
                "Today's picture in \(.applicationName)",
            ],
            shortTitle: "Page of the day",
            systemImageName: "sun.max.fill"
        )
        AppShortcut(
            intent: ColorSurprisePictureIntent(),
            phrases: [
                "Surprise me in \(.applicationName)",
                "Color a surprise picture in \(.applicationName)",
            ],
            shortTitle: "Surprise me",
            systemImageName: "dice.fill"
        )
        AppShortcut(
            intent: OpenColoringPageIntent(),
            phrases: [
                "Color the \(\.$picture) in \(.applicationName)",
                "Open the \(\.$picture) in \(.applicationName)",
            ],
            shortTitle: "Color a Picture",
            systemImageName: "paintbrush.pointed.fill"
        )
        AppShortcut(
            intent: OpenStickerBookIntent(),
            phrases: [
                "Open my sticker book in \(.applicationName)",
                "Show my stickers in \(.applicationName)",
            ],
            shortTitle: "Sticker Book",
            systemImageName: "star.square.on.square.fill"
        )
        AppShortcut(
            intent: KeepColoringIntent(),
            phrases: [
                "Keep coloring in \(.applicationName)",
                "Continue my drawing in \(.applicationName)",
            ],
            shortTitle: "Keep Coloring",
            systemImageName: "paintbrush.pointed.fill"
        )
        AppShortcut(
            intent: StartArtShowIntent(),
            phrases: [
                "Start the Art Show in \(.applicationName)",
                "Show my pictures in \(.applicationName)",
            ],
            shortTitle: "Art Show",
            systemImageName: "play.rectangle.fill"
        )
    }
}
