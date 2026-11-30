import UIKit
import WidgetKit

/// Keeps the Fridge Door widget's pictures up to date: the newest finished drawings, small,
/// in the folder the app and its widget share. Nothing leaves the device.
enum FridgeDoor {
    /// The App Group both the app and the widget extension belong to.
    static let groupID = "group.com.alice.turcanu.ColorBuddySwift"
    static let widgetKind = "FridgeDoor"
    static let maxPictures = 6
    /// Widgets have little memory to spare; this is plenty for the large size.
    private static let maxPixels: CGFloat = 640

    private static let queue = DispatchQueue(label: "ColorBuddySwift.fridgeDoor", qos: .utility)
    /// What was last written, so unchanged drawings never touch the disk or wake the widget.
    @MainActor private static var lastSignature = ""

    static var folder: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)?
            .appending(path: "Fridge", directoryHint: .isDirectory)
    }

    @MainActor
    static func update(from store: ArtworkStore) {
        // Without the App Group (a build that isn't signed for it) there's nowhere to put them.
        guard let folder else { return }
        let finished = store.artworks.filter(\.isFinished).prefix(maxPictures)
        let items: [(file: String, title: String, image: UIImage)] = finished.compactMap { artwork in
            guard let image = store.preview(for: artwork) else { return nil }
            let title = artwork.page.flatMap { $0 == .blank ? nil : $0.title } ?? ""
            return ("\(artwork.id.uuidString)-\(Int(artwork.updated.timeIntervalSince1970)).jpg", title, image)
        }
        let signature = items.map(\.file).joined(separator: ",")
        guard signature != lastSignature else { return }
        lastSignature = signature

        queue.async {
            let manager = FileManager.default
            try? manager.createDirectory(at: folder, withIntermediateDirectories: true)
            var shelf: [[String: String]] = []
            var keep: Set<String> = ["shelf.json"]
            for item in items {
                let url = folder.appending(path: item.file)
                if !manager.fileExists(atPath: url.path) {
                    guard let data = shrink(item.image).jpegData(compressionQuality: 0.85),
                          (try? data.write(to: url, options: .atomic)) != nil else {
                        // Try again next time instead of waiting for the drawings to change.
                        Task { @MainActor in lastSignature = "" }
                        continue
                    }
                }
                shelf.append(["file": item.file, "title": item.title])
                keep.insert(item.file)
            }
            if let data = try? JSONSerialization.data(withJSONObject: shelf) {
                try? data.write(to: folder.appending(path: "shelf.json"), options: .atomic)
            }
            // Pictures that came off the fridge.
            for name in (try? manager.contentsOfDirectory(atPath: folder.path)) ?? [] where !keep.contains(name) {
                try? manager.removeItem(at: folder.appending(path: name))
            }
            DispatchQueue.main.async {
                WidgetCenter.shared.reloadTimelines(ofKind: widgetKind)
            }
        }
    }

    private static func shrink(_ image: UIImage) -> UIImage {
        let longest = max(image.size.width * image.scale, image.size.height * image.scale)
        guard longest > maxPixels else { return image }
        let factor = maxPixels / longest
        let size = CGSize(width: image.size.width * image.scale * factor, height: image.size.height * image.scale * factor)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
