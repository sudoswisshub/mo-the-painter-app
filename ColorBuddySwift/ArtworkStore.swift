import Foundation
import Observation
import UIKit

/// One drawing of a coloring page. A page can have any number of them.
struct Artwork: Codable, Identifiable, Hashable {
    let id: UUID
    /// The page's raw value, kept as a string so an index written by a newer version with more pages still loads.
    let pageID: String
    var updated: Date
    /// Saved to Photos with Done at least once. Optional so indexes from before 1.5 still decode.
    var finished: Bool?
    /// How much of the page has a fill, from 0 to 1; nil for pages with too few parts to count
    /// (and for drawings from before 1.6).
    var progress: Double? = nil

    var page: ColoringPage? { ColoringPage(rawValue: pageID) }
    var isFinished: Bool { finished == true }
}

/// Keeps every drawing as its own JSON file (strokes make these grow well past what UserDefaults
/// is meant for) plus a PNG preview, with a small index that keeps them in newest-first order.
/// A drawing is only listed while it has something on it, so opening a fresh page and leaving keeps nothing.
@Observable
final class ArtworkStore {
    /// One store for the whole app, so every iPad window (Split View, Stage Manager) sees the same drawings
    /// and two windows never write the index file from separate copies.
    static let shared = ArtworkStore()

    /// Where states lived before they moved to files; read once to migrate, then removed.
    private static let legacyStorageKey = "ColorBuddySwift.artworkStates.v1"
    private static let emptyState = #"{"fills":{},"strokes":[]}"#
    /// One serial queue so a delete can never be overtaken by an earlier, slower write of the same file.
    /// User-initiated, not utility: the writes are tiny, and a busy device must not starve an artist's drawing
    /// of disk time before the app is closed.
    @ObservationIgnored private let io = DispatchQueue(label: "ColorBuddySwift.artworkStore", qos: .userInitiated)
    /// The last state written per drawing, so unchanged saves don't touch the disk.
    @ObservationIgnored private var writtenStates: [UUID: String] = [:]
    /// Late messages from an open canvas must not resurrect a drawing deleted in another window.
    @ObservationIgnored private var deletedIDs: Set<UUID> = []

    /// Newest first.
    private(set) var artworks: [Artwork] = [] {
        didSet { pageIndex = nil }
    }
    /// Each page's drawings, newest first, sorted out once per change to `artworks`. The library asks
    /// about every tile it shows on every redraw, and looking through all the drawings for each
    /// question made that grow with pages times drawings.
    @ObservationIgnored private var pageIndex: [String: [Artwork]]?
    /// Colored previews shown in the library and the page gallery, one per drawing.
    private(set) var previews: [UUID: UIImage] = [:]
    /// Deleted drawings, newest deletion first, kept for `trashDays` so a grown-up can bring one back.
    private(set) var trashed: [TrashedArtwork] = []
    /// A failed disk write keeps its in-memory drawing, so a family can retry or make a backup.
    var saveFailed = false

    struct TrashedArtwork: Codable, Identifiable, Hashable {
        let artwork: Artwork
        let deleted: Date
        var id: UUID { artwork.id }
    }

    static let trashDays = 30

    init(defaults: UserDefaults = .standard) {
        artworks = Self.loadIndex()
        migratePerPageFiles()
        migrateLegacyStates(from: defaults)
        artworks.sort { $0.updated > $1.updated }
        loadTrash()
        loadPreviews()
        pruneScans()
    }

    /// Scanned pages whose drawings are gone for good (not in the library, not in Recently Deleted).
    /// Runs on the store's queue after launch. A scan made in the last day is kept, so one being added
    /// right now never loses its page.
    private func pruneScans() {
        io.async {
            let manager = FileManager.default
            guard let scans = try? manager.contentsOfDirectory(at: ScannedPages.directory, includingPropertiesForKeys: [.contentModificationDateKey]),
                  !scans.isEmpty else { return }
            var used: Set<String> = []
            for folder in [Self.directory, Self.trashDirectory] {
                let files = (try? manager.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
                for file in files where file.pathExtension == "json" && file.lastPathComponent.hasPrefix("\(ColoringPage.scanned.rawValue)_") {
                    let state = try? String(contentsOf: file, encoding: .utf8)
                    if let scan = ScannedPages.scanID(inState: state) { used.insert(scan) }
                }
            }
            let dayAgo = Date.now.addingTimeInterval(-24 * 60 * 60)
            for scan in scans where scan.pathExtension == "svg" && !used.contains(scan.deletingPathExtension().lastPathComponent) {
                let modified = (try? scan.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .now
                if modified < dayAgo { try? manager.removeItem(at: scan) }
            }
        }
    }

    /// Reads previews off the main thread, so launch doesn't wait on one file per drawing.
    /// A preview set or deleted meanwhile wins over the one read from disk.
    private func loadPreviews() {
        let listed = artworks
        io.async { [weak self] in
            var loaded: [UUID: UIImage] = [:]
            for artwork in listed {
                if let image = UIImage(contentsOfFile: Self.previewURL(for: artwork.id, pageID: artwork.pageID).path) {
                    loaded[artwork.id] = image
                }
            }
            guard !loaded.isEmpty else { return }
            DispatchQueue.main.async {
                guard let self else { return }
                let current = Set(self.artworks.map(\.id))
                for (id, image) in loaded where current.contains(id) && self.previews[id] == nil {
                    self.previews[id] = image
                }
            }
        }
    }

    // MARK: Reading

    func artworks(for page: ColoringPage) -> [Artwork] {
        // Reading `artworks` first keeps a view that asks this redrawing when the drawings change.
        let listed = artworks
        if let pageIndex { return pageIndex[page.rawValue] ?? [] }
        let sorted = Dictionary(grouping: listed, by: \.pageID)
        pageIndex = sorted
        return sorted[page.rawValue] ?? []
    }

    func isStarted(_ page: ColoringPage) -> Bool {
        !artworks(for: page).isEmpty
    }

    func isFinished(_ page: ColoringPage) -> Bool {
        artworks(for: page).contains(where: \.isFinished)
    }

    func preview(for artwork: Artwork) -> UIImage? {
        previews[artwork.id]
    }

    /// The newest drawing's preview, shown on the page's library tile.
    func latestPreview(for page: ColoringPage) -> UIImage? {
        artworks(for: page).lazy.compactMap { self.previews[$0.id] }.first
    }

    /// The newest state of a drawing: the one just handed over if there is one (it may not be on disk yet),
    /// otherwise what's saved.
    func currentState(for id: UUID) -> String? {
        if let state = writtenStates[id] { return state }
        return artworks.first { $0.id == id }.flatMap(state(for:))
    }

    /// Read from disk when a drawing is opened, so states aren't all kept in memory.
    func state(for artwork: Artwork) -> String? {
        if let state = writtenStates[artwork.id] { return state }
        guard let data = try? Data(contentsOf: Self.stateURL(for: artwork.id, pageID: artwork.pageID)) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    /// Every fill used across all drawings, as stored ("#3D7AF5", "glitter:#3D7AF5"), for the grown-ups' favorite color.
    /// States are read and parsed off the main thread: with many large drawings that is a lot of disk and JSON work.
    @MainActor
    func allFillPaints() async -> [String] {
        // Copied here, on the main thread where the store changes, before the work moves off it.
        let cached = writtenStates
        let listed = artworks
        return await Task.detached(priority: .utility) { () -> [String] in
            var paints: [String] = []
            for artwork in listed {
                let state = cached[artwork.id]
                    ?? (try? Data(contentsOf: Self.stateURL(for: artwork.id, pageID: artwork.pageID))).flatMap { String(data: $0, encoding: .utf8) }
                guard let data = state?.data(using: .utf8),
                      let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let fills = json["fills"] as? [String: String] else { continue }
                paints.append(contentsOf: fills.values)
            }
            return paints
        }.value
    }

    // MARK: Writing

    func setState(_ state: String, for id: UUID, page: ColoringPage) {
        guard !deletedIDs.contains(id), !trashed.contains(where: { $0.id == id }) else { return }
        guard writtenStates[id] != state else { return }
        writtenStates[id] = state

        if state == Self.emptyState {
            // A cleared drawing leaves the gallery; undoing the clear brings it back under the same id.
            delete(id)
            return
        }

        if let index = artworks.firstIndex(where: { $0.id == id }) {
            var artwork = artworks.remove(at: index)
            artwork.updated = Date()
            artworks.insert(artwork, at: 0)
        } else {
            artworks.insert(Artwork(id: id, pageID: page.rawValue, updated: Date()), at: 0)
        }

        let url = Self.stateURL(for: id, pageID: page.rawValue)
        let data = Data(state.utf8)
        let index = artworks
        enqueueWrite {
            // The drawing reaches the disk before the index lists it.
            Self.writeNow(data, to: url) && Self.writeIndex(index)
        }
    }

    /// Called once a drawing is saved to Photos with Done; it earns a star in the library and gallery.
    func markFinished(_ id: UUID) {
        guard let index = artworks.firstIndex(where: { $0.id == id }), !artworks[index].isFinished else { return }
        artworks[index].finished = true
        let snapshot = artworks
        enqueueWrite {
            Self.writeIndex(snapshot)
        }
    }

    /// Kept with the drawing for the library's progress ring. Small changes aren't worth writing.
    func setProgress(_ progress: Double, for id: UUID) {
        guard let index = artworks.firstIndex(where: { $0.id == id }) else { return }
        let rounded = (min(max(progress, 0), 1) * 100).rounded() / 100
        if let old = artworks[index].progress, abs(old - rounded) < 0.01 { return }
        artworks[index].progress = rounded
        let snapshot = artworks
        enqueueWrite {
            Self.writeIndex(snapshot)
        }
    }

    func setPreview(_ image: UIImage, for id: UUID) {
        // A snapshot can land after a reset; never keep a preview for a drawing that isn't listed.
        guard let artwork = artworks.first(where: { $0.id == id }) else { return }

        previews[id] = image
        let url = Self.previewURL(for: id, pageID: artwork.pageID)
        enqueueWrite {
            guard let data = image.pngData() else { return false }
            return Self.writeNow(data, to: url)
        }
    }

    /// A new drawing that starts as a copy of this one, listed first, so an artist can try another
    /// version without losing the first. The copy has no star until it is saved to Photos itself.
    @discardableResult
    func duplicate(_ artwork: Artwork, id: UUID = UUID()) -> Artwork? {
        guard let page = artwork.page, let state = state(for: artwork) else { return nil }

        let copy = Artwork(id: id, pageID: artwork.pageID, updated: Date(), progress: artwork.progress)
        writtenStates[copy.id] = state
        artworks.insert(copy, at: 0)
        let preview = previews[artwork.id]
        if let preview {
            previews[copy.id] = preview
        }

        let stateURL = Self.stateURL(for: copy.id, pageID: page.rawValue)
        let previewURL = Self.previewURL(for: copy.id, pageID: page.rawValue)
        let data = Data(state.utf8)
        let index = artworks
        enqueueWrite {
            guard Self.writeNow(data, to: stateURL) else { return false }
            if let png = preview?.pngData() {
                guard Self.writeNow(png, to: previewURL) else { return false }
            }
            return Self.writeIndex(index)
        }
        return copy
    }

    func delete(_ id: UUID) {
        guard let artwork = artworks.first(where: { $0.id == id }) else { return }
        artworks.removeAll { $0.id == id }
        previews.removeValue(forKey: id)
        // Restoring identical content later (undo after a clear) must write it again.
        writtenStates[id] = Self.emptyState

        // No recording is erased here: clearing a drawing can be undone under the same id.

        let index = artworks
        let urls = [Self.stateURL(for: id, pageID: artwork.pageID), Self.previewURL(for: id, pageID: artwork.pageID)]
        io.async {
            // Files first: a listed drawing without a file is dropped at launch, but a file the index
            // no longer lists would come back as a recovered drawing.
            urls.forEach { try? FileManager.default.removeItem(at: $0) }
            Self.writeIndex(index)
        }
    }

    /// Removes every drawing, for the grown-ups area. Photos already saved to the Photos app stay there.
    func deleteAll() {
        let removed = artworks
        for artwork in removed {
            writtenStates[artwork.id] = Self.emptyState
        }
        artworks = []
        previews = [:]
        removed.forEach { VoiceNotes.shared.delete($0.id) }

        let urls = removed.flatMap { artwork in
            [Self.stateURL(for: artwork.id, pageID: artwork.pageID), Self.previewURL(for: artwork.id, pageID: artwork.pageID)]
        }
        io.async {
            urls.forEach { try? FileManager.default.removeItem(at: $0) }
            Self.writeIndex([])
        }
    }

    // MARK: Recently deleted

    /// Moves a drawing to Recently Deleted instead of erasing it.
    func moveToTrash(_ id: UUID) {
        guard let artwork = artworks.first(where: { $0.id == id }) else { return }
        deletedIDs.insert(id)
        artworks.removeAll { $0.id == id }
        previews.removeValue(forKey: id)
        writtenStates[id] = Self.emptyState
        trashed.insert(TrashedArtwork(artwork: artwork, deleted: .now), at: 0)
        let index = artworks
        let trash = trashed
        // Where the drawing's file is decides where it lives at launch, so each index is written to list
        // it before the move and to drop it after. An interruption leaves it in one place, never neither.
        io.async {
            Self.writeTrash(trash)
            Self.moveFiles(of: artwork, toTrash: true)
            Self.writeIndex(index)
        }
    }

    /// Every drawing to Recently Deleted, for the grown-ups area.
    func moveAllToTrash() {
        let removed = artworks
        guard !removed.isEmpty else { return }
        let deleted = Date.now
        for artwork in removed {
            deletedIDs.insert(artwork.id)
            writtenStates[artwork.id] = Self.emptyState
            trashed.insert(TrashedArtwork(artwork: artwork, deleted: deleted), at: 0)
        }
        artworks = []
        previews = [:]
        let trash = trashed
        // One index write per operation, rather than rewriting both indexes for every picture.
        io.async {
            Self.writeTrash(trash)
            for artwork in removed { Self.moveFiles(of: artwork, toTrash: true) }
            Self.writeIndex([])
        }
    }

    /// Brings a deleted drawing back, where it was in the newest-first order.
    func restoreFromTrash(_ id: UUID) {
        guard let entry = trashed.first(where: { $0.id == id }) else { return }
        // Wait for a pending deletion before reading its state. Cache it before listing the drawing,
        // so opening it immediately never races the asynchronous move back into the library.
        let state = io.sync {
            (try? Data(contentsOf: Self.stateURL(for: id, pageID: entry.artwork.pageID, inTrash: true)))
                .flatMap { String(data: $0, encoding: .utf8) }
        }
        guard let state else {
            saveFailed = true
            return
        }
        trashed.removeAll { $0.id == id }
        deletedIDs.remove(id)
        writtenStates[id] = state
        artworks.append(entry.artwork)
        artworks.sort { $0.updated > $1.updated }
        let index = artworks
        let trash = trashed
        io.async { [weak self] in
            Self.writeIndex(index)
            Self.moveFiles(of: entry.artwork, toTrash: false)
            Self.writeTrash(trash)
            let image = UIImage(contentsOfFile: Self.previewURL(for: entry.artwork.id, pageID: entry.artwork.pageID).path)
            DispatchQueue.main.async {
                guard let self, self.artworks.contains(where: { $0.id == id }) else { return }
                self.previews[id] = image
            }
        }
    }

    /// Erases deleted drawings for good: one, or (with nil) all of them.
    func eraseFromTrash(_ id: UUID?) {
        let erased = trashed.filter { id == nil || $0.id == id }
        trashed.removeAll { id == nil || $0.id == id }
        erased.forEach { VoiceNotes.shared.delete($0.id) }
        let trash = trashed
        io.async {
            for entry in erased {
                try? FileManager.default.removeItem(at: Self.stateURL(for: entry.artwork.id, pageID: entry.artwork.pageID, inTrash: true))
                try? FileManager.default.removeItem(at: Self.previewURL(for: entry.artwork.id, pageID: entry.artwork.pageID, inTrash: true))
            }
            Self.writeTrash(trash)
        }
    }

    func trashPreview(for entry: TrashedArtwork) -> UIImage? {
        UIImage(contentsOfFile: Self.previewURL(for: entry.artwork.id, pageID: entry.artwork.pageID, inTrash: true).path)
    }

    /// Reads Recently Deleted and lets go of drawings deleted more than `trashDays` ago.
    /// The files decide: an entry whose drawing isn't in the trash folder is dropped, and a drawing found
    /// there without an entry (the app stopped mid-move) is listed again, so nothing is lost or doubled.
    private func loadTrash() {
        let decoded = (try? Data(contentsOf: Self.trashIndexURL))
            .flatMap { try? JSONDecoder().decode([TrashedArtwork].self, from: $0) } ?? []
        let library = Set(artworks.map(\.id))
        let manager = FileManager.default

        var seen: Set<UUID> = []
        var entries = decoded.filter {
            $0.artwork.page != nil && !library.contains($0.id) && seen.insert($0.id).inserted
                && manager.fileExists(atPath: Self.stateURL(for: $0.id, pageID: $0.artwork.pageID, inTrash: true).path)
        }
        var changed = entries.count != decoded.count

        let files = (try? manager.contentsOfDirectory(at: Self.trashDirectory, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.pathExtension == "json" {
            guard let (pageID, id) = Self.drawingName(of: file), !seen.contains(id) else { continue }
            if library.contains(id) {
                // Also in the library: that copy is the live one.
                try? manager.removeItem(at: file)
                try? manager.removeItem(at: Self.previewURL(for: id, pageID: pageID, inTrash: true))
                continue
            }
            // Its deletion date wasn't saved; a full stay in Recently Deleted from now is the safe choice.
            entries.append(TrashedArtwork(artwork: Artwork(id: id, pageID: pageID, updated: .distantPast), deleted: .now))
            seen.insert(id)
            changed = true
        }
        entries.sort { $0.deleted > $1.deleted }

        // A preview left behind by an interrupted move follows its drawing.
        for entry in entries {
            Self.reunitePreview(id: entry.id, pageID: entry.artwork.pageID, inTrash: true)
        }
        for artwork in artworks {
            Self.reunitePreview(id: artwork.id, pageID: artwork.pageID, inTrash: false)
        }

        let cutoff = Date.now.addingTimeInterval(-Double(Self.trashDays) * 24 * 60 * 60)
        trashed = entries.filter { $0.deleted >= cutoff }
        let expired = entries.filter { $0.deleted < cutoff }
        if !expired.isEmpty {
            eraseExpired(expired)
        } else if changed {
            let trash = trashed
            io.async { Self.writeTrash(trash) }
        }
    }

    private static func reunitePreview(id: UUID, pageID: String, inTrash: Bool) {
        let here = previewURL(for: id, pageID: pageID, inTrash: inTrash)
        let there = previewURL(for: id, pageID: pageID, inTrash: !inTrash)
        let manager = FileManager.default
        guard !manager.fileExists(atPath: here.path), manager.fileExists(atPath: there.path) else { return }
        try? manager.createDirectory(at: here.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? manager.moveItem(at: there, to: here)
    }

    /// The page and drawing id in a file named <page>_<id>.json, for a page this version has.
    private static func drawingName(of file: URL) -> (String, UUID)? {
        let parts = file.deletingPathExtension().lastPathComponent.split(separator: "_", maxSplits: 1)
        guard parts.count == 2,
              let page = ColoringPage(rawValue: String(parts[0])),
              let id = UUID(uuidString: String(parts[1])) else { return nil }
        return (page.rawValue, id)
    }

    private func eraseExpired(_ entries: [TrashedArtwork]) {
        entries.forEach { VoiceNotes.shared.delete($0.id) }
        let trash = trashed
        io.async {
            for entry in entries {
                try? FileManager.default.removeItem(at: Self.stateURL(for: entry.artwork.id, pageID: entry.artwork.pageID, inTrash: true))
                try? FileManager.default.removeItem(at: Self.previewURL(for: entry.artwork.id, pageID: entry.artwork.pageID, inTrash: true))
            }
            Self.writeTrash(trash)
        }
    }

    private static func moveFiles(of artwork: Artwork, toTrash: Bool) {
        let manager = FileManager.default
        try? manager.createDirectory(at: trashDirectory, withIntermediateDirectories: true)
        // The state file moves last: where it is marks where the drawing lives.
        for (from, to) in [
            (previewURL(for: artwork.id, pageID: artwork.pageID, inTrash: !toTrash), previewURL(for: artwork.id, pageID: artwork.pageID, inTrash: toTrash)),
            (stateURL(for: artwork.id, pageID: artwork.pageID, inTrash: !toTrash), stateURL(for: artwork.id, pageID: artwork.pageID, inTrash: toTrash)),
        ] {
            guard manager.fileExists(atPath: from.path) else { continue }
            try? manager.removeItem(at: to)
            try? manager.moveItem(at: from, to: to)
        }
    }

    @discardableResult
    private static func writeTrash(_ trash: [TrashedArtwork]) -> Bool {
        guard let data = try? JSONEncoder().encode(trash) else { return false }
        return writeNow(data, to: trashIndexURL)
    }

    // MARK: Backup

    /// Every drawing (its details, what's drawn, and its preview) in one file, plus the sticker book,
    /// so a family can move to a new device or keep a copy. Restoring only adds: drawings already here stay.
    struct Backup: Codable {
        struct Drawing: Codable {
            let artwork: Artwork
            let state: String
            let preview: Data?
            /// The Talking Pictures recording, from 1.6 on.
            var voice: Data? = nil
        }

        var version = 1
        var created: Date
        var drawings: [Drawing]
        /// Sticker names and when each was earned (seconds since 1970).
        var stickers: [String: Double]?
        /// The library's Favorites, newest first, as page names.
        var favorites: [String]?
        /// Scanned drawings' pages, by scan id (from 1.6 on).
        var scans: [String: String]? = nil
    }

    func makeBackup(stickers: [String: Double]) -> Data? {
        var drawings: [Backup.Drawing] = []
        for artwork in artworks {
            // A backup must never silently omit a drawing that could not be read.
            guard let state = currentState(for: artwork.id) else { return nil }
            let preview = previews[artwork.id]?.pngData() ?? (try? Data(contentsOf: Self.previewURL(for: artwork.id, pageID: artwork.pageID)))
            drawings.append(Backup.Drawing(artwork: artwork, state: state, preview: preview, voice: VoiceNotes.shared.data(for: artwork.id)))
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let favorites = (UserDefaults.standard.string(forKey: Self.favoritesKey) ?? "").split(separator: ",").map(String.init)
        var scans: [String: String] = [:]
        for drawing in drawings where drawing.artwork.page == .scanned {
            // A scanned drawing is no good without its page.
            guard let scanID = ScannedPages.scanID(inState: drawing.state), let svg = ScannedPages.svg(for: scanID) else { continue }
            scans[scanID] = svg
        }
        return try? encoder.encode(Backup(created: .now, drawings: drawings, stickers: stickers, favorites: favorites, scans: scans.isEmpty ? nil : scans))
    }

    static func readBackup(_ data: Data) -> Backup? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let backup = try? decoder.decode(Backup.self, from: data), backup.version == 1,
              backup.drawings.allSatisfy({ isValidState($0.state) }) else { return nil }
        return backup
    }

    /// Reject malformed drawings before importing anything. The web canvas expects these containers.
    private static func isValidState(_ state: String) -> Bool {
        guard let object = try? JSONSerialization.jsonObject(with: Data(state.utf8)),
              let drawing = object as? [String: Any],
              drawing["fills"] is [String: String],
              let strokes = drawing["strokes"] as? [Any] else { return false }
        return strokes.allSatisfy { item in
            if item is String { return true } // Legacy SVG polyline strokes.
            guard let stroke = item as? [String: Any],
                  let points = stroke["p"] as? [Double], points.count >= 2,
                  points.count.isMultiple(of: 2), points.allSatisfy(\.isFinite),
                  let width = stroke["w"] as? Double, width.isFinite, width > 0 else { return false }
            return true
        }
    }

    /// Where the library keeps Favorites.
    static let favoritesKey = "ColorBuddySwift.favoritePages"

    /// Adds a backup's Favorites after the ones already here.
    static func restoreFavorites(_ favorites: [String]) {
        let defaults = UserDefaults.standard
        var list = (defaults.string(forKey: favoritesKey) ?? "").split(separator: ",").map(String.init)
        for page in favorites where !list.contains(page) && ColoringPage(rawValue: page) != nil {
            list.append(page)
        }
        defaults.set(list.joined(separator: ","), forKey: favoritesKey)
    }

    /// Adds the backup's drawings that aren't here yet (and whose pages this version has), newest first.
    /// Returns how many were added.
    @discardableResult
    func restore(_ backup: Backup) -> Int {
        guard backup.version == 1 else { return 0 }
        var known = Set(artworks.map(\.id)).union(trashed.map(\.id))
        let added = backup.drawings.filter {
            $0.artwork.page != nil && $0.state != Self.emptyState && Self.isValidState($0.state)
                && known.insert($0.artwork.id).inserted
        }
        guard !added.isEmpty else { return 0 }
        // Scanned pages first, so their drawings open with them.
        for (scanID, svg) in backup.scans ?? [:] where ScannedPages.svg(for: scanID) == nil && ScannedPages.isSafe(svg) {
            ScannedPages.save(svg, as: scanID)
        }
        for drawing in added {
            deletedIDs.remove(drawing.artwork.id)
            writtenStates[drawing.artwork.id] = drawing.state
            if let data = drawing.preview, let image = UIImage(data: data) {
                previews[drawing.artwork.id] = image
            }
            if let voice = drawing.voice {
                VoiceNotes.shared.restore(voice, for: drawing.artwork.id)
            }
        }
        artworks = (artworks + added.map(\.artwork)).sorted { $0.updated > $1.updated }
        let index = artworks
        enqueueWrite {
            for drawing in added {
                guard Self.writeNow(Data(drawing.state.utf8), to: Self.stateURL(for: drawing.artwork.id, pageID: drawing.artwork.pageID)) else { return false }
                if let preview = drawing.preview {
                    guard Self.writeNow(preview, to: Self.previewURL(for: drawing.artwork.id, pageID: drawing.artwork.pageID)) else { return false }
                }
            }
            // The drawings reach the disk before the index lists them.
            return Self.writeIndex(index)
        }
        return added.count
    }

    // MARK: Migration

    /// Version 1.0 kept one drawing per page in States/<page>.json and Previews/<page>.png.
    /// Each becomes a drawing of its own. Old files go only once the new ones and the index are on disk;
    /// if the index can't be written, the new copies are removed so the next launch starts clean.
    private func migratePerPageFiles() {
        var added: [Artwork] = []
        var oldFiles: [URL] = []
        var newFiles: [URL] = []

        for page in ColoringPage.allCases {
            let oldState = Self.legacyStateURL(for: page)
            guard let data = try? Data(contentsOf: oldState) else { continue }
            // Empty, or already copied by a migration that was cut short before it could clean up.
            guard let state = String(data: data, encoding: .utf8), state != Self.emptyState, !isStarted(page) else {
                oldFiles.append(oldState)
                oldFiles.append(Self.legacyPreviewURL(for: page))
                continue
            }

            // Older than anything drawn from now on, in page order.
            let artwork = Artwork(id: UUID(), pageID: page.rawValue, updated: Date(timeIntervalSince1970: Double(added.count)))
            let newState = Self.stateURL(for: artwork.id, pageID: artwork.pageID)
            guard Self.writeNow(data, to: newState) else { continue }
            newFiles.append(newState)
            oldFiles.append(oldState)

            let oldPreview = Self.legacyPreviewURL(for: page)
            let newPreview = Self.previewURL(for: artwork.id, pageID: artwork.pageID)
            if let preview = try? Data(contentsOf: oldPreview), Self.writeNow(preview, to: newPreview) {
                newFiles.append(newPreview)
                oldFiles.append(oldPreview)
            }
            added.append(artwork)
        }

        guard !oldFiles.isEmpty else { return }
        let index = artworks + added
        guard Self.writeIndex(index) else {
            newFiles.forEach { try? FileManager.default.removeItem(at: $0) }
            return
        }
        artworks = index
        oldFiles.forEach { try? FileManager.default.removeItem(at: $0) }
    }

    /// Moves states the earliest versions kept in UserDefaults into files. The old key is only
    /// cleared once every state is safely on disk, so a failed write is retried on the next launch.
    private func migrateLegacyStates(from defaults: UserDefaults) {
        guard let legacy = defaults.dictionary(forKey: Self.legacyStorageKey) as? [String: String] else { return }

        var added: [Artwork] = []
        var newFiles: [URL] = []
        var complete = true
        for page in ColoringPage.allCases {
            guard let state = legacy[page.rawValue], state != Self.emptyState, !isStarted(page) else { continue }
            let artwork = Artwork(id: UUID(), pageID: page.rawValue, updated: Date(timeIntervalSince1970: 0))
            let url = Self.stateURL(for: artwork.id, pageID: artwork.pageID)
            if Self.writeNow(Data(state.utf8), to: url) {
                added.append(artwork)
                newFiles.append(url)
            } else {
                complete = false
            }
        }

        if !added.isEmpty {
            let index = artworks + added
            guard Self.writeIndex(index) else {
                newFiles.forEach { try? FileManager.default.removeItem(at: $0) }
                return
            }
            artworks = index
        }
        if complete {
            defaults.removeObject(forKey: Self.legacyStorageKey)
        }
    }

    // MARK: Files

    private func enqueueWrite(_ operation: @escaping () -> Bool) {
        io.async { [weak self] in
            guard !operation() else { return }
            DispatchQueue.main.async { self?.saveFailed = true }
        }
    }

    /// Waits for every queued disk write to finish (used by tests).
    func waitForDiskWrites() {
        io.sync {}
    }

    /// Retries the latest content, not the older snapshot that originally failed.
    func retrySaving() {
        saveFailed = false
        let index = artworks
        let states = writtenStates
        let images = previews
        enqueueWrite {
            for artwork in index {
                if let state = states[artwork.id],
                   !Self.writeNow(Data(state.utf8), to: Self.stateURL(for: artwork.id, pageID: artwork.pageID)) {
                    return false
                }
                if let data = images[artwork.id]?.pngData() {
                    guard Self.writeNow(data, to: Self.previewURL(for: artwork.id, pageID: artwork.pageID)) else { return false }
                }
            }
            return Self.writeIndex(index)
        }
    }

    /// The folder everything is kept under. Tests point it at a temporary folder before making a store.
    static var baseDirectory = URL.applicationSupportDirectory

    private static var directory: URL {
        baseDirectory.appending(path: "Artworks", directoryHint: .isDirectory)
    }

    private static var indexURL: URL {
        directory.appending(path: "index.json")
    }

    /// Recently Deleted keeps its files apart, so the index check at launch never lists them.
    private static var trashDirectory: URL {
        directory.appending(path: "Trash", directoryHint: .isDirectory)
    }

    private static var trashIndexURL: URL {
        trashDirectory.appending(path: "trash.json")
    }

    /// Files are named <page>_<id> so a drawing can be traced back to its page even without the index.
    private static func stateURL(for id: UUID, pageID: String, inTrash: Bool = false) -> URL {
        (inTrash ? trashDirectory : directory).appending(path: "\(pageID)_\(id.uuidString).json")
    }

    private static func previewURL(for id: UUID, pageID: String, inTrash: Bool = false) -> URL {
        (inTrash ? trashDirectory : directory).appending(path: "\(pageID)_\(id.uuidString).png")
    }

    private static func legacyStateURL(for page: ColoringPage) -> URL {
        baseDirectory
            .appending(path: "States", directoryHint: .isDirectory)
            .appending(path: "\(page.rawValue).json")
    }

    private static func legacyPreviewURL(for page: ColoringPage) -> URL {
        baseDirectory
            .appending(path: "Previews", directoryHint: .isDirectory)
            .appending(path: "\(page.rawValue).png")
    }

    /// The index, plus any drawing on disk it doesn't list (if the app was killed between writing
    /// the two), so a drawing is never lost from the gallery.
    private static func loadIndex() -> [Artwork] {
        var artworks: [Artwork] = []
        if let data = try? Data(contentsOf: indexURL),
           let decoded = try? JSONDecoder().decode([Artwork].self, from: data) {
            var seen: Set<UUID> = []
            artworks = decoded.filter {
                $0.page != nil && seen.insert($0.id).inserted
                    && FileManager.default.fileExists(atPath: stateURL(for: $0.id, pageID: $0.pageID).path)
            }
        }

        var listed = Set(artworks.map(\.id))
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.pathExtension == "json" {
            guard let (pageID, id) = drawingName(of: file), !listed.contains(id) else { continue }
            artworks.append(Artwork(id: id, pageID: pageID, updated: Date(timeIntervalSince1970: 0)))
            listed.insert(id)
        }
        return artworks
    }

    @discardableResult
    private static func writeIndex(_ artworks: [Artwork]) -> Bool {
        guard let data = try? JSONEncoder().encode(artworks) else { return false }
        return writeNow(data, to: indexURL)
    }

    @discardableResult
    private static func writeNow(_ data: Data, to url: URL) -> Bool {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }
}
