import SwiftUI

/// The library's actions for the Pictures menu, published by the window that is in front.
struct LibraryMenuActions {
    var surprise: (() -> Void)?
    var artShow: (() -> Void)?
    var stickers: (() -> Void)?
    var search: (() -> Void)?
    var grownUps: (() -> Void)?
}

struct LibraryMenuActionsKey: FocusedValueKey {
    typealias Value = LibraryMenuActions
}

extension FocusedValues {
    var libraryMenuActions: LibraryMenuActions? {
        get { self[LibraryMenuActionsKey.self] }
        set { self[LibraryMenuActionsKey.self] = newValue }
    }
}

/// The Pictures menu: shown in the iPad menu bar and in the list that appears when ⌘ is held,
/// so keyboard shortcuts can be found. Its items work only while the library is on screen.
struct LibraryMenu: Commands {
    @FocusedValue(\.libraryMenuActions) private var actions

    var body: some Commands {
        CommandMenu("Pictures") {
            Button("Find a picture") { actions?.search?() }
                .keyboardShortcut("f", modifiers: .command)
                .disabled(actions?.search == nil)
            Button("Surprise me") { actions?.surprise?() }
                .keyboardShortcut("r", modifiers: .command)
                .disabled(actions?.surprise == nil)
            Button("Art Show") { actions?.artShow?() }
                .keyboardShortcut("p", modifiers: [.command, .shift])
                .disabled(actions?.artShow == nil)
            Button("Sticker Book") { actions?.stickers?() }
                .keyboardShortcut("s", modifiers: [.command, .shift])
                .disabled(actions?.stickers == nil)
        }
        // The app menu's Settings item (⌘,) opens the grown-ups area, behind its question,
        // instead of the iPad's Settings app.
        CommandGroup(replacing: .appSettings) {
            Button("For grown-ups") { actions?.grownUps?() }
                .keyboardShortcut(",", modifiers: .command)
                .disabled(actions?.grownUps == nil)
        }
    }
}
