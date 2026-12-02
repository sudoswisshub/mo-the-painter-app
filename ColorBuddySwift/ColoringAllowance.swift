import Foundation
import Observation
import Security

/// Without Mo Unlimited, five new pictures can be started each week (Monday to Sunday). A picture counts
/// once something is on it. After the fifth, coloring is locked until Monday, saved pictures included;
/// looking at them never is. During the Santa Edition, the calendar's
/// picture of the day can be started once a day on top of that.
@MainActor
@Observable
final class ColoringAllowance {
    static let shared = ColoringAllowance()
    nonisolated static let weeklyLimit = 5

    struct State: Codable, Equatable {
        var weekStart: Date
        var drawings: Set<UUID> = []
        /// The day the calendar's extra picture was last used, as "2026-12-1".
        var giftDay: String?
        /// Copies and scans nobody has opened yet. They count when they're made, so each may still be
        /// opened once: otherwise the one that used the last place would lock before it was ever colored.
        var unopened: Set<UUID> = []
    }

    /// Where the count is kept; the Keychain in the app, so it usually outlives a reinstall.
    struct Storage {
        var load: () -> Data?
        var save: (Data) -> Void
    }

    private enum Start: Equatable {
        case weekly
        case gift(day: String)
    }

    private(set) var state: State
    /// Pictures open right now, in any window, with nothing on them yet. Each holds a place.
    private var held: Set<UUID> = []
    /// Every picture started since launch that isn't counted yet. Kept after its screen closes,
    /// because the canvas can hand over one last save on the way out.
    @ObservationIgnored private var starts: [UUID: Start] = [:]
    @ObservationIgnored private let storage: Storage
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let timeZone: () -> TimeZone
    @ObservationIgnored private let isUnlimited: () -> Bool

    init(storage: Storage = .keychain, now: @escaping () -> Date = { .now },
         timeZone: @escaping () -> TimeZone = { .current },
         isUnlimited: @escaping () -> Bool = { MainActor.assumeIsolated { MoUnlimited.shared.isActive } }) {
        self.storage = storage
        self.now = now
        self.timeZone = timeZone
        self.isUnlimited = isUnlimited
        state = storage.load().flatMap { try? JSONDecoder().decode(State.self, from: $0) }
            ?? State(weekStart: Self.weekStart(of: now(), timeZone: timeZone()))
        rollOver()
    }

    /// New pictures still free this week, not counting ones held by an open blank page.
    var remaining: Int {
        let waiting = held.filter { starts[$0] == .weekly }.count
        return max(0, Self.weeklyLimit - state.drawings.count - waiting)
    }

    /// Takes a place for a new picture. `isGift`: it's the calendar's picture of the day.
    /// False once the week's pictures are used up.
    func begin(_ id: UUID, isGift: Bool = false) -> Bool {
        rollOver()
        if isUnlimited() { return true }
        let gift = Start.gift(day: today)
        if isGift, state.giftDay != today, !held.contains(where: { starts[$0] == gift }) {
            starts[id] = gift
        } else if remaining > 0 {
            starts[id] = .weekly
        } else {
            return false
        }
        held.insert(id)
        return true
    }

    /// Something was colored on the picture: now it counts, once. Pictures that weren't begun here are saved
    /// ones opened again, and never count.
    func colored(_ id: UUID) {
        guard let start = starts.removeValue(forKey: id) else { return }
        held.remove(id)
        rollOver()
        // Subscribed while the picture was open.
        if isUnlimited() { return }
        if case .gift(let day) = start, state.giftDay != day {
            state.giftDay = day
        } else {
            state.drawings.insert(id)
        }
        save()
    }

    /// The picture's screen closed. A blank one gives its place back.
    func closed(_ id: UUID) {
        held.remove(id)
    }

    /// A picture that begins with something on it: a copy or a scan.
    func take(_ id: UUID) -> Bool {
        guard begin(id) else { return false }
        colored(id)
        if state.drawings.contains(id) {
            state.unopened.insert(id)
            save()
        }
        return true
    }

    /// The week's pictures are all used, so saved ones can't be colored either. Open blank pages don't count
    /// here: they may still come to nothing.
    var isLocked: Bool {
        !isUnlimited() && state.drawings.count >= Self.weeklyLimit
    }

    /// Whether a saved picture may be opened to color now. Asked when it opens; one already open is never cut off.
    func reopen(_ id: UUID) -> Bool {
        rollOver()
        let isFirstOpening = state.unopened.remove(id) != nil
        if isFirstOpening { save() }
        return isFirstOpening || !isLocked
    }

    /// Starts the count over on Monday. A clock set back never gives pictures back: the count carries on
    /// in the earlier week, so one set far ahead by mistake doesn't lock the app for years either.
    func rollOver() {
        let week = Self.weekStart(of: now(), timeZone: timeZone())
        guard week != state.weekStart else { return }
        if week > state.weekStart {
            state.drawings = []
            state.unopened = []
        }
        state.weekStart = week
        save()
    }

    static func weekStart(of date: Date, timeZone: TimeZone) -> Date {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = timeZone
        return calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? date
    }

    private var today: String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone()
        let parts = calendar.dateComponents([.year, .month, .day], from: now())
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    private func save() {
        if let data = try? JSONEncoder().encode(state) { storage.save(data) }
    }
}

extension ColoringAllowance.State {
    /// A count saved by a version without some field still loads: one that didn't would start over at five.
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        weekStart = try values.decode(Date.self, forKey: .weekStart)
        drawings = try values.decodeIfPresent(Set<UUID>.self, forKey: .drawings) ?? []
        giftDay = try values.decodeIfPresent(String.self, forKey: .giftDay)
        unopened = try values.decodeIfPresent(Set<UUID>.self, forKey: .unopened) ?? []
    }
}

extension ColoringAllowance.Storage {
    private static var item: [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: "com.alice.turcanu.ColorBuddySwift",
            kSecAttrAccount: "coloringAllowance",
        ]
    }

    /// Only on this device: not synced and not moved to another one.
    static var keychain: Self {
        Self(
            load: {
                var query = item
                query[kSecReturnData] = true
                var found: CFTypeRef?
                return SecItemCopyMatching(query as CFDictionary, &found) == errSecSuccess ? found as? Data : nil
            },
            save: { data in
                let status = SecItemUpdate(item as CFDictionary, [kSecValueData: data] as CFDictionary)
                guard status == errSecItemNotFound else { return }
                var added = item
                added[kSecValueData] = data
                added[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
                SecItemAdd(added as CFDictionary, nil)
            }
        )
    }
}
