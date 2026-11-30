import SwiftUI
import UIKit

struct ColoringMenuActions {
    var done: (() -> Void)?
    var showMissing: (() -> Void)?
    var magicColors: (() -> Void)?
    var zoomIn: (() -> Void)?
    var zoomOut: (() -> Void)?
    var wholePicture: (() -> Void)?
}

struct ColoringMenuActionsKey: FocusedValueKey {
    typealias Value = ColoringMenuActions
}

extension FocusedValues {
    var coloringMenuActions: ColoringMenuActions? {
        get { self[ColoringMenuActionsKey.self] }
        set { self[ColoringMenuActionsKey.self] = newValue }
    }
}

/// The Coloring menu: Done and zooming, listed in the iPad menu bar and when ⌘ is held.
/// Its items work only while a picture is open. Undo and Redo stay on their buttons (⌘Z, ⇧⌘Z),
/// so the Edit menu's own Undo keeps working in text fields.
struct ColoringMenu: Commands {
    @FocusedValue(\.coloringMenuActions) private var actions

    var body: some Commands {
        CommandMenu("Coloring") {
            Button("Done, save to Photos") { actions?.done?() }
                .keyboardShortcut("s", modifiers: .command)
                .disabled(actions?.done == nil)
            Button("Show what's left to color") { actions?.showMissing?() }
                .keyboardShortcut("f", modifiers: .command)
                .disabled(actions?.showMissing == nil)
            Button("Magic colors") { actions?.magicColors?() }
                .keyboardShortcut("m", modifiers: [.command, .shift])
                .disabled(actions?.magicColors == nil)
            Divider()
            Button("Zoom In") { actions?.zoomIn?() }
                .keyboardShortcut("=", modifiers: .command)
                .disabled(actions?.zoomIn == nil)
            Button("Zoom Out") { actions?.zoomOut?() }
                .keyboardShortcut("-", modifiers: .command)
                .disabled(actions?.zoomOut == nil)
            Button("See the whole picture") { actions?.wholePicture?() }
                .keyboardShortcut("0", modifiers: .command)
                .disabled(actions?.wholePicture == nil)
        }
    }
}

extension Notification.Name {
    /// Posted when the device is shaken.
    static let deviceDidShake = Notification.Name("ColorBuddySwift.deviceDidShake")
}

extension UIWindow {
    /// Shakes reach the window when nothing else handles them; the coloring screen listens for them.
    open override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        if motion == .motionShake {
            NotificationCenter.default.post(name: .deviceDidShake, object: self)
        }
        super.motionEnded(motion, with: event)
    }
}
