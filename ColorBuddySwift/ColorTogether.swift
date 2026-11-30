import Combine
import GroupActivities
import SwiftUI

/// Color Together: during a FaceTime call, family members open the same page and color it at the
/// same time with SharePlay. Bucket fills are shared (brush strokes stay on each device).
/// Only works inside a call the family already started, and only once a grown-up turns it on.
struct ColorTogetherActivity: GroupActivity {
    static let activityIdentifier = "com.alice.turcanu.ColorBuddySwift.color-together"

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

/// What travels between devices: region fills, keyed by region id. White means "no fill".
private struct FillsMessage: Codable {
    let pageID: String
    let fills: [String: String]
}

@MainActor
@Observable
final class ColorTogether {
    static let shared = ColorTogether()
    static let enabledKey = "ColorBuddySwift.colorTogether"
    private static let white = "#FFFFFF"

    static var isEnabled: Bool {
        UserDefaults.standard.bool(forKey: enabledKey)
    }

    /// The page the shared session is about, while there is one.
    private(set) var pageID: String?
    /// Everyone in the session, including this device.
    private(set) var participantCount = 0
    /// There's a FaceTime call this device could share with.
    private(set) var isEligible = false
    /// Bumped whenever fills arrive from another device; the coloring screen then takes them.
    private(set) var remoteRevision = 0

    var isActive: Bool { pageID != nil }

    @ObservationIgnored private var session: GroupSession<ColorTogetherActivity>?
    @ObservationIgnored private var messenger: GroupSessionMessenger?
    @ObservationIgnored private var subscriptions = Set<AnyCancellable>()
    @ObservationIgnored private var tasks: [Task<Void, Never>] = []
    @ObservationIgnored private let groupState = GroupStateObserver()
    @ObservationIgnored private var listening = false
    /// The fills both sides are known to have, so only changes are sent.
    @ObservationIgnored private var known: [String: String] = [:]
    /// The newest fills on this device's canvas, for catching up someone who just joined.
    @ObservationIgnored private var local: [String: String] = [:]
    @ObservationIgnored private var localPageID: String?
    @ObservationIgnored private var pending: [String: String] = [:]

    private init() {
        isEligible = groupState.isEligibleForGroupSession
        groupState.$isEligibleForGroupSession
            .receive(on: DispatchQueue.main)
            .sink { [weak self] eligible in self?.isEligible = eligible }
            .store(in: &subscriptions)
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

    /// Offers to color this page together on the current FaceTime call.
    func start(_ page: ColoringPage) {
        let activity = ColorTogetherActivity(pageID: page.rawValue)
        Task {
            switch await activity.prepareForActivation() {
            case .activationPreferred:
                _ = try? await activity.activate()
            default:
                break
            }
        }
    }

    func leave() {
        session?.leave()
        reset()
    }

    private func configure(_ session: GroupSession<ColorTogetherActivity>) {
        // One shared picture at a time.
        if self.session != nil { leave() }
        guard Self.isEnabled else {
            session.leave()
            return
        }
        self.session = session
        let messenger = GroupSessionMessenger(session: session, deliveryMode: .reliable)
        self.messenger = messenger
        pageID = session.activity.pageID
        known = [:]

        session.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                if case .invalidated = state { self?.reset() }
            }
            .store(in: &subscriptions)

        session.$activeParticipants
            .receive(on: DispatchQueue.main)
            .sink { [weak self] participants in
                guard let self else { return }
                let grew = participants.count > participantCount
                participantCount = participants.count
                // Someone new: send them everything colored so far.
                if grew { sendAll() }
            }
            .store(in: &subscriptions)

        tasks.append(Task { [weak self] in
            for await (message, _) in messenger.messages(of: FillsMessage.self) {
                self?.receive(message)
            }
        })

        session.join()
    }

    private func reset() {
        tasks.forEach { $0.cancel() }
        tasks = []
        // Keep the eligibility subscription, drop the session ones.
        subscriptions = []
        groupState.$isEligibleForGroupSession
            .receive(on: DispatchQueue.main)
            .sink { [weak self] eligible in self?.isEligible = eligible }
            .store(in: &subscriptions)
        session = nil
        messenger = nil
        pageID = nil
        participantCount = 0
        known = [:]
        pending = [:]
    }

    // MARK: Fills

    /// Every saved state of the open drawing comes through here; changed fills go to everyone else.
    func noteState(_ state: String?, page: ColoringPage) {
        let fills = Self.fills(in: state)
        local = fills
        localPageID = page.rawValue
        guard pageID == page.rawValue else { return }

        var changes: [String: String] = [:]
        for (id, paint) in fills where known[id] != paint {
            changes[id] = paint
        }
        for id in known.keys where fills[id] == nil && known[id] != Self.white {
            changes[id] = Self.white
        }
        guard !changes.isEmpty else { return }
        changes.forEach { known[$0.key] = $0.value }
        send(changes)
    }

    /// Fills that arrived and haven't been put on the canvas yet, as JSON for the canvas.
    func takePending(for page: ColoringPage) -> String? {
        guard pageID == page.rawValue, !pending.isEmpty,
              let data = try? JSONSerialization.data(withJSONObject: pending),
              let json = String(data: data, encoding: .utf8) else { return nil }
        pending = [:]
        return json
    }

    private func sendAll() {
        guard let pageID, localPageID == pageID, !local.isEmpty else { return }
        local.forEach { known[$0.key] = $0.value }
        send(local)
    }

    private func send(_ fills: [String: String]) {
        guard let messenger, let pageID else { return }
        let message = FillsMessage(pageID: pageID, fills: fills)
        Task {
            try? await messenger.send(message)
        }
    }

    private func receive(_ message: FillsMessage) {
        guard message.pageID == pageID else { return }
        var fresh = false
        for (id, paint) in message.fills where known[id] != paint && local[id] != paint {
            known[id] = paint
            pending[id] = paint
            fresh = true
        }
        if fresh { remoteRevision += 1 }
    }

    private static func fills(in state: String?) -> [String: String] {
        guard let data = state?.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let fills = json["fills"] as? [String: String] else { return [:] }
        return fills
    }
}
