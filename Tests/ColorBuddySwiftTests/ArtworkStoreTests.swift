import XCTest
import UIKit
@testable import ColorBuddySwift

/// Saving, Recently Deleted, recovery after an interrupted move, and backups.
/// Each test uses its own temporary folder and reopens the store to read back what reached the disk.
final class ArtworkStoreTests: XCTestCase {
    private var root: URL!
    private var originalBase: URL!
    private var defaults: UserDefaults!

    private let drawn = ##"{"fills":{"a":"#FF0000"},"strokes":[{"c":"#000000","w":10,"p":[0,0,5,5]}]}"##
    private let empty = #"{"fills":{},"strokes":[]}"#

    override func setUp() {
        super.setUp()
        originalBase = ArtworkStore.baseDirectory
        root = FileManager.default.temporaryDirectory.appending(path: "ArtworkStoreTests-\(UUID().uuidString)")
        ArtworkStore.baseDirectory = root
        defaults = UserDefaults(suiteName: "ArtworkStoreTests-\(UUID().uuidString)")
    }

    override func tearDown() {
        ArtworkStore.baseDirectory = originalBase
        try? FileManager.default.removeItem(at: root)
        super.tearDown()
    }

    private var artworksFolder: URL { root.appending(path: "Artworks") }
    private var trashFolder: URL { artworksFolder.appending(path: "Trash") }

    private func file(_ id: UUID, _ page: ColoringPage = .cat, ext: String = "json", inTrash: Bool = false) -> URL {
        (inTrash ? trashFolder : artworksFolder).appending(path: "\(page.rawValue)_\(id.uuidString).\(ext)")
    }

    private func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    /// A store reopened from disk, as on the next launch.
    private func reopen(_ store: ArtworkStore? = nil) -> ArtworkStore {
        store?.waitForDiskWrites()
        let reopened = ArtworkStore(defaults: defaults)
        reopened.waitForDiskWrites()
        return reopened
    }

    private func write(_ text: String, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: url)
    }

    // MARK: Saving

    func testSavedDrawingIsListedAfterReopening() {
        let store = reopen()
        let id = UUID()
        store.setState(drawn, for: id, page: .cat)

        let reopened = reopen(store)
        XCTAssertEqual(reopened.artworks.map(\.id), [id])
        XCTAssertEqual(reopened.state(for: reopened.artworks[0]), drawn)
        XCTAssertFalse(reopened.saveFailed)
    }

    func testClearingADrawingRemovesIt() {
        let store = reopen()
        let id = UUID()
        store.setState(drawn, for: id, page: .cat)
        store.setState(empty, for: id, page: .cat)

        XCTAssertTrue(store.artworks.isEmpty)
        let reopened = reopen(store)
        XCTAssertTrue(reopened.artworks.isEmpty)
        XCTAssertFalse(exists(file(id)))
    }

    func testDeletedDrawingStaysDeleted() {
        let store = reopen()
        let id = UUID()
        store.setState(drawn, for: id, page: .cat)
        store.delete(id)

        XCTAssertTrue(reopen(store).artworks.isEmpty)
    }

    func testDrawingMissingFromTheIndexIsRecovered() throws {
        let id = UUID()
        try write(drawn, to: file(id, .dog))

        XCTAssertEqual(reopen().artworks.map(\.id), [id])
    }

    // MARK: Recently Deleted

    func testTrashAndRestoreSurviveReopening() {
        let store = reopen()
        let id = UUID()
        store.setState(drawn, for: id, page: .cat)
        store.moveToTrash(id)

        var reopened = reopen(store)
        XCTAssertTrue(reopened.artworks.isEmpty)
        XCTAssertEqual(reopened.trashed.map(\.id), [id])
        XCTAssertTrue(exists(file(id, inTrash: true)))

        reopened.restoreFromTrash(id)
        XCTAssertEqual(reopened.currentState(for: id), drawn)
        reopened = reopen(reopened)
        XCTAssertEqual(reopened.artworks.map(\.id), [id])
        XCTAssertTrue(reopened.trashed.isEmpty)
    }

    func testLateSaveCannotBringBackATrashedDrawing() {
        let store = reopen()
        let id = UUID()
        store.setState(drawn, for: id, page: .cat)
        store.moveToTrash(id)
        store.setState(drawn + " ", for: id, page: .cat)

        XCTAssertTrue(store.artworks.isEmpty)
        XCTAssertTrue(reopen(store).artworks.isEmpty)
    }

    func testEraseFromTrashRemovesFiles() {
        let store = reopen()
        let id = UUID()
        store.setState(drawn, for: id, page: .cat)
        store.moveToTrash(id)
        store.eraseFromTrash(id)

        let reopened = reopen(store)
        XCTAssertTrue(reopened.trashed.isEmpty)
        XCTAssertFalse(exists(file(id, inTrash: true)))
    }

    /// The app stopped after moving the files but before either index was rewritten.
    func testDrawingMovedToTrashWithoutAnEntryIsListedThere() throws {
        let store = reopen()
        let id = UUID()
        store.setState(drawn, for: id, page: .cat)
        store.waitForDiskWrites()
        try FileManager.default.createDirectory(at: trashFolder, withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: file(id), to: file(id, inTrash: true))

        let reopened = reopen()
        XCTAssertTrue(reopened.artworks.isEmpty)
        XCTAssertEqual(reopened.trashed.map(\.id), [id])
        // It gets a full stay in Recently Deleted rather than expiring at once.
        XCTAssertGreaterThan(reopened.trashed[0].deleted, Date.now.addingTimeInterval(-60))
    }

    /// The app stopped after listing the drawing in Recently Deleted but before moving its files.
    func testTrashEntryWhoseFilesNeverMovedStaysInTheLibrary() throws {
        let store = reopen()
        let id = UUID()
        store.setState(drawn, for: id, page: .cat)
        store.waitForDiskWrites()
        let entry = ArtworkStore.TrashedArtwork(artwork: store.artworks[0], deleted: .now)
        try FileManager.default.createDirectory(at: trashFolder, withIntermediateDirectories: true)
        try JSONEncoder().encode([entry]).write(to: trashFolder.appending(path: "trash.json"))

        let reopened = reopen()
        XCTAssertEqual(reopened.artworks.map(\.id), [id])
        XCTAssertTrue(reopened.trashed.isEmpty)
    }

    /// The state file moved but its preview was left behind.
    func testPreviewLeftBehindFollowsItsDrawing() throws {
        let id = UUID()
        try write(drawn, to: file(id, inTrash: true))
        try XCTUnwrap(UIImage(systemName: "star")?.pngData()).write(to: file(id, ext: "png"))

        let reopened = reopen()
        XCTAssertEqual(reopened.trashed.map(\.id), [id])
        XCTAssertTrue(exists(file(id, ext: "png", inTrash: true)))
        XCTAssertFalse(exists(file(id, ext: "png")))
    }

    func testDrawingInBothFoldersKeepsTheLibraryCopy() throws {
        let id = UUID()
        try write(drawn, to: file(id))
        try write(drawn, to: file(id, inTrash: true))

        let reopened = reopen()
        XCTAssertEqual(reopened.artworks.map(\.id), [id])
        XCTAssertTrue(reopened.trashed.isEmpty)
        XCTAssertFalse(exists(file(id, inTrash: true)))
    }

    // MARK: Previews

    func testPreviewsLoadAfterLaunch() throws {
        let id = UUID()
        try write(drawn, to: file(id))
        try XCTUnwrap(UIImage(systemName: "star")?.pngData()).write(to: file(id, ext: "png"))

        let store = reopen()
        let loaded = expectation(description: "preview loaded")
        DispatchQueue.main.async {
            if store.previews[id] != nil { loaded.fulfill() }
        }
        wait(for: [loaded], timeout: 2)
    }

    // MARK: Backup

    func testBackupRestoresOnlyMissingDrawings() throws {
        let store = reopen()
        let kept = UUID(), trashed = UUID()
        store.setState(drawn, for: kept, page: .cat)
        store.setState(drawn, for: trashed, page: .dog)
        let data = try XCTUnwrap(store.makeBackup(stickers: ["star": 1]))
        let backup = try XCTUnwrap(ArtworkStore.readBackup(data))
        XCTAssertEqual(backup.drawings.count, 2)
        XCTAssertEqual(backup.stickers, ["star": 1])

        // Already here, or in Recently Deleted: neither is added again.
        store.moveToTrash(trashed)
        XCTAssertEqual(store.restore(backup), 0)

        let fresh = UUID()
        let elsewhere = ArtworkStore.Backup(created: .now, drawings: [
            .init(artwork: Artwork(id: fresh, pageID: "cat", updated: .now), state: drawn, preview: nil),
            .init(artwork: Artwork(id: UUID(), pageID: "no-such-page", updated: .now), state: drawn, preview: nil),
            .init(artwork: Artwork(id: fresh, pageID: "cat", updated: .now), state: drawn, preview: nil),
        ])
        XCTAssertEqual(store.restore(elsewhere), 1)
        XCTAssertEqual(Set(reopen(store).artworks.map(\.id)), [kept, fresh])
    }

    func testMalformedBackupsAreRejected() throws {
        func backup(version: Int = 1, state: String) throws -> Data {
            var value = ArtworkStore.Backup(created: .now, drawings: [
                .init(artwork: Artwork(id: UUID(), pageID: "cat", updated: .now), state: state, preview: nil),
            ])
            value.version = version
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            return try encoder.encode(value)
        }

        XCTAssertNotNil(ArtworkStore.readBackup(try backup(state: drawn)))
        XCTAssertNil(ArtworkStore.readBackup(try backup(version: 2, state: drawn)))
        XCTAssertNil(ArtworkStore.readBackup(try backup(state: "not json")))
        XCTAssertNil(ArtworkStore.readBackup(try backup(state: #"{"fills":[],"strokes":[]}"#)))
        XCTAssertNil(ArtworkStore.readBackup(try backup(state: #"{"fills":{},"strokes":[{"w":5,"p":[0,0,1]}]}"#)))
        XCTAssertNil(ArtworkStore.readBackup(try backup(state: #"{"fills":{},"strokes":[{"w":0,"p":[0,0,1,1]}]}"#)))
        XCTAssertNil(ArtworkStore.readBackup(Data("garbage".utf8)))
    }
}

/// The code-built Lottie sparkles on the celebration card must parse, or they silently show nothing.
final class SparkleBurstTests: XCTestCase {
    func testSparkleAnimationLoads() throws {
        let animation = try XCTUnwrap(SparkleBurst.animation)
        XCTAssertEqual(animation.endFrame, 60)
    }
}
