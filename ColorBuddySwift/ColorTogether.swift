import Combine
import GroupActivities
import SwiftUI

/// Color Together: during a FaceTime call, family members open the same page and color it at the
/// same time with SharePlay. Bucket fills are shared (brush strokes stay on each device).
/// Only works inside a call the family already started, and only once a grown-up turns it on.
struct ColorTogetherActivity: GroupActivity {
    static let activityIdentifier = "com.alice.turcanu.ColorBuddySwift.color-together"

    /// Tells the device that started this activity from the ones joining it.
    var id = UUID()
    /// The page everyone colors.
    let pageID: String

    var metadata: GroupActivityMetadata {
        var metadata = GroupActivityMetadata()
        metadata.title = String(localized: "Color Together")
        metadata.subtitle = ColoringPage(rawValue: pageID)?.title
        metadata.type = .generic
        metadata.supportsContinuationOnTV = false
        return metadata
    }
}

/// One part's fill and when it was made. The newest edit wins on every device, whatever order messages arrive in.
struct SharedFill: Codable, Equatable {
    /// White means "no fill".
    var paint: String
    /// Counts up with every edit anyone makes.
    var clock: Int
    /// Breaks ties between edits made at the same moment, the same way on every device.
    var author: String

    func isNewer(than other: SharedFill?) -> Bool {
        guard let other else { return true }
        return (clock, author) > (other.clock, other.author)
    }
}

/// Works out what to tell the other devices and what to put on this one's canvas.
struct FillSync {
    static let white = "#FFFFFF"

    let author: String
    /// The newest known edit of each part.
    private(set) var shared: [String: SharedFill] = [:]
    /// Fills from other devices the canvas hasn't confirmed yet. Saved states may still predate
    /// these, so a difference there isn't something the artist did.
    private(set) var unconfirmed: [String: String] = [:]
    private var local: [String: String] = [:]
    private var clock = 0

    init(author: String) {
        self.author = author
    }

    /// The drawing was saved: returns the artist's own changes, to send to everyone else.
    mutating func noteLocal(_ fills: [String: String]) -> [String: SharedFill] {
        local = fills
        var changes: [String: SharedFill] = [:]
        for id in Set(fills.keys).union(shared.keys) where unconfirmed[id] == nil {
            let paint = fills[id] ?? Self.white
            guard paint != shared[id]?.paint ?? Self.white else { continue }
            changes[id] = SharedFill(paint: paint, clock: clock + 1, author: author)
        }
        if !changes.isEmpty {
            clock += 1
            shared.merge(changes) { _, new in new }
        }
        return changes
    }

    /// Takes edits from another device. Returns whether there is anything new for the canvas.
    mutating func receive(_ fills: [String: SharedFill]) -> Bool {
        var fresh = false
        for (id, fill) in fills {
            clock = max(clock, fill.clock)
            guard fill.isNewer(than: shared[id]) else { continue }
            shared[id] = fill
            unconfirmed[id] = fill.paint
            fresh = true
        }
        return fresh
    }

    /// The canvas has put these on. A part that has changed again since then keeps waiting.
    mutating func confirm(_ fills: [String: String]) {
        for (id, paint) in fills where unconfirmed[id] == paint {
            unconfirmed[id] = nil
        }
    }

    /// The canvas (re)loaded from the last saved drawing: fills it got after that save are needed again.
    mutating func canvasLoaded() {
        for (id, fill) in shared where fill.author != author && local[id] ?? Self.white != fill.paint {
            unconfirmed[id] = fill.paint
        }
    }
}

/// What travels between devices: region fills, keyed by region id.
private struct FillsMessage: Codable {
    let pageID: String
    let fills: [String: SharedFill]
}

@MainActor
@Observable
final class ColorTogether {
    static let shared = ColorTogether()
    static let enabledKey = "ColorBuddySwift.colorTogether"

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: enabledKey)
    }

    /// The page the shared session is about, while there is one.
    private(set) var pageID: String?
    /// The drawing on this device that takes part. Nil until a window has opened one.
    private(set) var drawingID: UUID?
    /// Goes up with every session, even when two in a row share a page.
    private(set) var sessionSerial = 0
    /// Everyone in the session, including this device.
    private(set) var participantCount = 0
    /// There's a FaceTime call this device could share with.
    private(set) var isEligible = false
    /// Bumped whenever fills arrive from another device; the coloring screen then takes them.
    private(set) var remoteRevision = 0

    var isActive: Bool { pageID != nil }
    /// This device joined a session and its page still has to be opened.
    var needsDrawing: Bool { isActive && drawingID == nil }

    @ObservationIgnored private var session: GroupSession<ColorTogetherActivity>?
    @ObservationIgnored private var messenger: GroupSessionMessenger?
    @ObservationIgnored private var subscriptions = Set<AnyCancellable>()
    @ObservationIgnored private var tasks: [Task<Void, Never>] = []
    @ObservationIgnored private let groupState = GroupStateObserver()
    @ObservationIgnored private var eligibility: AnyCancellable?
    @ObservationIgnored private var listening = false
    @ObservationIgnored private var sync = FillSync(author: UUID().uuidString)
    @ObservationIgnored private var participants: Set<Participant> = []
    /// The newest fills of each drawing open on a coloring screen.
    @ObservationIgnored private var openFills: [UUID: [String: String]] = [:]
    /// The activity started on this device, and the drawing it was started from.
    @ObservationIgnored private var started: (activity: UUID, drawing: UUID)?

    private init() {
        isEligible = groupState.isEligibleForGroupSession
        eligibility = groupState.$isEligibleForGroupSession
            .receive(on: DispatchQueue.main)
            .sink { [weak self] eligible in self?.isEligible = eligible }
    }

    /// Waits for sessions started here or joined from FaceTime. Called once at launch.
    func listen() {
        guard !listening else { return }
        listening = true
        Task {
            for await session in ColorTogetherActivity.sessions() {
                configure(session)
            }
        }
    }

    /// Offers to color this drawing's page together on the current FaceTime call.
    func start(_ page: ColoringPage, drawing: UUID) {
        let activity = ColorTogetherActivity(pageID: page.rawValue)
        started = (activity.id, drawing)
        Task {
            var activated = false
            if case .activationPreferred = await activity.prepareForActivation() {
                activated = (try? await activity.activate()) ?? false
            }
            if !activated && started?.activity == activity.id { started = nil }
        }
    }

    /// A window opened this fresh drawing for the session that was joined.
    func join(with drawing: UUID) {
        guard needsDrawing else { return }
        drawingID = drawing
    }

    func leave() {
        session?.leave()
        reset()
    }

    private func configure(_ session: GroupSession<ColorTogetherActivity>) {
        // One shared picture at a time.
        if self.session != nil { leave() }
        // Scanned pages exist on one device only, and another version may have pages this one doesn't.
        guard Self.isEnabled, let page = ColoringPage(rawValue: session.activity.pageID), page != .scanned else {
            session.leave()
            return
        }
        let startedDrawing = started?.activity == session.activity.id ? started?.drawing : nil
        started = nil
        if let startedDrawing, openFills[startedDrawing] == nil {
            // The artist left the drawing before the session began.
            session.leave()
            return
        }

        self.session = session
        let messenger = GroupSessionMessenger(session: session, deliveryMode: .reliable)
        self.messenger = messenger
        sync = FillSync(author: session.localParticipant.id.uuidString)
        // The starter's picture is the one everyone gets; joining devices begin with a fresh drawing.
        if let startedDrawing {
            _ = sync.noteLocal(openFills[startedDrawing] ?? [:])
        }
        pageID = session.activity.pageID
        drawingID = startedDrawing
        sessionSerial += 1

        session.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                if case .invalidated = state { self?.reset() }
            }
            .store(in: &subscriptions)

        session.$activeParticipants
            .receive(on: DispatchQueue.main)
            .sink { [weak self, weak session] current in
                guard let self, let session else { return }
                let newcomers = current.subtracting(participants).subtracting([session.localParticipant])
                participants = current
                participantCount = current.count
                // Someone new: send them everything colored so far. The others already have it.
                if !newcomers.isEmpty { send(sync.shared, to: .only(newcomers)) }
            }
            .store(in: &subscriptions)

        tasks.append(Task { [weak self] in
            for await (message, _) in messenger.messages(of: FillsMessage.self) {
                guard !Task.isCancelled else { return }
                self?.receive(message)
            }
        })

        session.join()
    }

    private func reset() {
        tasks.forEach { $0.cancel() }
        tasks = []
        subscriptions = []
        session = nil
        messenger = nil
        pageID = nil
        drawingID = nil
        participants = []
        participantCount = 0
        sync = FillSync(author: UUID().uuidString)
    }

    // MARK: Fills

    /// A coloring screen opened with this drawing.
    func opened(_ drawing: UUID, state: String?) {
        guard openFills[drawing] == nil else { return }
        openFills[drawing] = [:]
        noteState(state, drawing: drawing)
    }

    /// Every saved state of an open drawing comes through here; changed fills go to everyone else.
    func noteState(_ state: String?, drawing: UUID) {
        // A screen on its way out can still report one last save.
        guard openFills[drawing] != nil else { return }
        let fills = Self.fills(in: state)
        openFills[drawing] = fills
        guard drawing == drawingID else { return }
        send(sync.noteLocal(fills), to: .all)
    }

    /// The coloring screen went away.
    func closed(_ drawing: UUID) {
        openFills[drawing] = nil
        if drawing == drawingID { leave() }
    }

    /// Fills that arrived and aren't on the canvas yet, as JSON for the canvas. They are offered
    /// again until the canvas confirms them, because a command can be lost on the way.
    func pendingFills(for drawing: UUID) -> String? {
        guard drawing == drawingID, !sync.unconfirmed.isEmpty,
              let data = try? JSONEncoder().encode(sync.unconfirmed) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func confirmFills(_ json: String, drawing: UUID) {
        guard drawing == drawingID,
              let fills = try? JSONDecoder().decode([String: String].self, from: Data(json.utf8)) else { return }
        sync.confirm(fills)
    }

    func canvasLoaded(_ drawing: UUID) {
        if drawing == drawingID { sync.canvasLoaded() }
    }

    private func send(_ fills: [String: SharedFill], to participants: Participants) {
        guard let messenger, let pageID, !fills.isEmpty else { return }
        let message = FillsMessage(pageID: pageID, fills: fills)
        Task {
            try? await messenger.send(message, to: participants)
        }
    }

    private func receive(_ message: FillsMessage) {
        guard message.pageID == pageID else { return }
        if sync.receive(message.fills) { remoteRevision += 1 }
    }

    private static func fills(in state: String?) -> [String: String] {
        guard let data = state?.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let fills = json["fills"] as? [String: String] else { return [:] }
        return fills
    }
}
