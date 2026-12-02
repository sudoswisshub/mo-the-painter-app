import SwiftUI

@main
struct ColorBuddySwiftApp: App {
    init() {
        if NSClassFromString("XCTestCase") == nil { MoUnlimited.shared.start() }
        // Lets Siri and Spotlight offer "Color the Dinosaur" and the like for every page.
        ColorBuddyShortcuts.updateAppShortcutParameters()
    }

    var body: some Scene {
        // A window can be opened on a page ("Open in New Window" on iPad); the first window opens on the library.
        WindowGroup(for: String.self) { $pageToOpen in
            RootView(pageToOpen: $pageToOpen)
        }
        .commands {
            LibraryMenu()
            ColoringMenu()
        }
    }
}
