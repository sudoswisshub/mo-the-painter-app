import XCTest
@testable import ColorBuddySwift

/// Color Together's rules for whose fill wins, without a FaceTime call.
final class FillSyncTests: XCTestCase {
    private let red = "#FF0000", green = "#00FF00", blue = "#0000FF"

    func testOnlyChangesAreSent() {
        var a = FillSync(author: "a")
        XCTAssertEqual(a.noteLocal(["x": red]).mapValues(\.paint), ["x": red])
        XCTAssertTrue(a.noteLocal(["x": red]).isEmpty)
        XCTAssertEqual(a.noteLocal(["x": red, "y": blue]).mapValues(\.paint), ["y": blue])
        XCTAssertEqual(a.noteLocal(["x": red]).mapValues(\.paint), ["y": FillSync.white])
    }

    func testFreshJoinerSendsNothingAndGetsEverything() {
        var host = FillSync(author: "host"), joiner = FillSync(author: "joiner")
        _ = host.noteLocal(["x": red])
        XCTAssertTrue(joiner.noteLocal([:]).isEmpty)
        XCTAssertTrue(joiner.receive(host.shared))
        XCTAssertEqual(joiner.unconfirmed, ["x": red])
    }

    /// The canvas saved just before a remote fill landed: its absence isn't an erase.
    func testStaleSaveDoesNotEraseARemoteFill() {
        var a = FillSync(author: "a"), b = FillSync(author: "b")
        _ = a.receive(b.noteLocal(["x": red]))
        XCTAssertEqual(a.noteLocal(["y": blue]).mapValues(\.paint), ["y": blue])
        a.confirm(["x": red])
        XCTAssertTrue(a.noteLocal(["x": red, "y": blue]).isEmpty)
    }

    func testUndoOfAConfirmedRemoteFillIsSent() {
        var a = FillSync(author: "a"), b = FillSync(author: "b")
        _ = a.receive(b.noteLocal(["x": red]))
        a.confirm(["x": red])
        let undo = a.noteLocal([:])
        XCTAssertEqual(undo.mapValues(\.paint), ["x": FillSync.white])
        XCTAssertTrue(b.receive(undo))
    }

    func testConfirmingAnOlderFillKeepsTheNewerOneWaiting() {
        var a = FillSync(author: "a"), b = FillSync(author: "b")
        _ = a.receive(b.noteLocal(["x": red]))
        _ = a.receive(b.noteLocal(["x": green]))
        a.confirm(["x": red])
        XCTAssertEqual(a.unconfirmed, ["x": green])
    }

    func testCrossingEditsEndUpTheSameEverywhere() {
        var a = FillSync(author: "a"), b = FillSync(author: "b")
        let fromA = a.noteLocal(["x": red]), fromB = b.noteLocal(["x": blue])
        XCTAssertTrue(a.receive(fromB))
        XCTAssertFalse(b.receive(fromA))
        XCTAssertEqual(a.shared, b.shared)
    }

    func testLateCatchUpCannotBringBackOldColors() {
        var a = FillSync(author: "a"), b = FillSync(author: "b")
        _ = b.receive(a.noteLocal(["x": red]))
        let old = a.shared
        b.confirm(["x": red])
        _ = b.noteLocal(["x": blue])
        XCTAssertFalse(b.receive(old))
        XCTAssertEqual(b.shared["x"]?.paint, blue)
    }

    func testReloadedCanvasGetsUnsavedRemoteFillsAgain() {
        var a = FillSync(author: "a"), b = FillSync(author: "b")
        _ = a.receive(b.noteLocal(["x": red]))
        a.confirm(["x": red])
        a.canvasLoaded()
        XCTAssertEqual(a.unconfirmed, ["x": red])
        XCTAssertTrue(a.noteLocal([:]).isEmpty)
    }
}

/// Which drawing takes part in a session.
@MainActor
final class ColorTogetherTests: XCTestCase {
    func testADrawingOutsideASessionHasNothingPending() {
        let id = UUID()
        ColorTogether.shared.opened(id, state: ##"{"fills":{"x":"#FF0000"},"strokes":[]}"##)
        defer { ColorTogether.shared.closed(id) }
        XCTAssertFalse(ColorTogether.shared.needsDrawing)
        ColorTogether.shared.join(with: id)
        XCTAssertNil(ColorTogether.shared.drawingID)
        XCTAssertNil(ColorTogether.shared.pendingFills(for: id))
    }
}
