import SwiftUI

/// The Santa Edition: from December 1 to 26 the library turns evergreen with falling snow and offers a
/// calendar with a picture behind each of 24 doors. Grown-ups can turn it off; the pages themselves stay
/// in Holidays all year (and can be hidden in Choose Pictures like any other).
enum SantaEdition {
    static let enabledKey = "ColorBuddySwift.santaEdition"
    static let doorsKey = "ColorBuddySwift.santaCalendar.doors"

    /// The pages made for this edition.
    static let pages: [ColoringPage] = [
        .santaclaus, .reindeer, .elf, .santaworkshop, .candycane, .jinglebells, .santacookies,
        .santafriends, .wavingsanta, .santabunny, .santapanda, .robin, .rockinghorse, .ornament, .angel,
    ]

    /// What's behind each door, the 1st to the 24th.
    static let doors: [ColoringPage] = [
        .snowflake, .candycane, .robin, .reindeer, .gingerbread, .jinglebells, .snowman, .elf,
        .hotchocolate, .rockinghorse, .stocking, .santapanda, .gift, .ornament, .santaworkshop, .santabunny,
        .wavingsanta, .wreath, .angel, .santafriends, .santa, .christmastree, .santacookies, .santaclaus,
    ]

    static let evergreen = Color(red: 0.13, green: 0.43, blue: 0.36)

    static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    /// Christmas is on the Gregorian calendar, whichever one the device uses.
    private static func parts(_ date: Date, _ timeZone: TimeZone) -> DateComponents {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.dateComponents([.year, .month, .day], from: date)
    }

    static func isSeason(_ date: Date = .now, timeZone: TimeZone = .current) -> Bool {
        let parts = parts(date, timeZone)
        return parts.month == 12 && (1...26).contains(parts.day ?? 0)
    }

    /// The last door that may be opened: today's number, or 24 from Christmas Eve on; 0 out of season.
    static func lastDoor(on date: Date = .now, timeZone: TimeZone = .current) -> Int {
        isSeason(date, timeZone: timeZone) ? min(parts(date, timeZone).day ?? 0, doors.count) : 0
    }

    static func year(of date: Date = .now, timeZone: TimeZone = .current) -> Int {
        parts(date, timeZone).year ?? 0
    }

    /// The page behind a door. One a grown-up hid is swapped for another from the calendar;
    /// nil only when all of them are hidden.
    static func page(behind door: Int, hidden: Set<ColoringPage>) -> ColoringPage? {
        guard (1...doors.count).contains(door) else { return nil }
        let page = doors[door - 1]
        if !hidden.contains(page) { return page }
        let shown = doors.filter { !hidden.contains($0) }
        return shown.isEmpty ? nil : shown[door % shown.count]
    }

    /// What's behind today's door, which is free to color once today; nil out of season or turned off.
    static var todaysPage: ColoringPage? {
        guard isEnabled else { return nil }
        return page(behind: lastDoor(), hidden: HiddenPages.current)
    }

    /// The opened doors, kept as "2026:1,2,3", so each December starts with every door shut.
    static func openedDoors(_ raw: String, year: Int) -> Set<Int> {
        let halves = raw.split(separator: ":")
        guard halves.count == 2, Int(halves[0]) == year else { return [] }
        return Set(halves[1].split(separator: ",").compactMap { Int($0) })
    }

    static func rawDoors(_ doors: Set<Int>, year: Int) -> String {
        "\(year):" + doors.sorted().map(String.init).joined(separator: ",")
    }
}

/// Snow drifting down behind the library. Holds still with Reduce Motion and in Low Power Mode.
struct Snowfall: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let still = reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: still || scenePhase != .active)) { context in
            let time = still ? 0 : context.date.timeIntervalSinceReferenceDate
            Canvas { canvas, size in
                guard size.width > 0, size.height > 0 else { return }
                for index in 0..<48 {
                    // Fixed but scattered: each flake has its own column, speed and size.
                    let seed = Double(index)
                    let column = (seed * 0.618034).truncatingRemainder(dividingBy: 1)
                    let start = (seed * 0.754878).truncatingRemainder(dividingBy: 1)
                    let radius = 1.8 + Double(index % 5) * 0.8
                    let fall = (start + time * (0.018 + radius * 0.006)).truncatingRemainder(dividingBy: 1)
                    let x = column * size.width + sin(time * 0.6 + seed) * 14
                    let y = fall * (size.height + 20) - 10
                    let flake = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                    canvas.fill(Path(ellipseIn: flake), with: .color(.white.opacity(0.35 + Double(index % 3) * 0.15)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Santa's Calendar: 24 doors, one more each day. An opened door keeps showing its picture.
struct SantaCalendarView: View {
    let artworkStore: ArtworkStore
    let onPick: (ColoringPage) -> Void
    let onClose: () -> Void

    @AppStorage(SantaEdition.doorsKey) private var doorsRaw = ""
    @AppStorage(HiddenPages.key) private var hiddenRaw = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// A door tapped before its day shakes its number.
    @State private var tooEarly: Int?
    @State private var shakes = 0
    @State private var opening = false

    private let columns = [GridItem(.adaptive(minimum: 78, maximum: 120), spacing: 14)]

    var body: some View {
        TimelineView(.everyMinute) { context in
            content(on: context.date)
        }
        .background(SantaEdition.evergreen.ignoresSafeArea())
    }

    private func content(on date: Date) -> some View {
        let year = SantaEdition.year(of: date)
        let last = SantaEdition.lastDoor(on: date)
        let opened = SantaEdition.openedDoors(doorsRaw, year: year)
        let hidden = HiddenPages.pages(from: hiddenRaw)
        return VStack(spacing: 0) {
            HStack {
                Text("Santa's Calendar")
                    .font(.system(.title, design: .rounded).weight(.heavy))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.black.opacity(0.18), in: Circle())
                }
                .buttonStyle(.plain)
                .roundHover()
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Close")
            }
            .padding(20)

            ScrollView {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(1...SantaEdition.doors.count, id: \.self) { door in
                        if let page = SantaEdition.page(behind: door, hidden: hidden) {
                            doorButton(door, page: page, isOpen: opened.contains(door) && door <= last,
                                       canOpen: door <= last, isToday: door == last, year: year, opened: opened)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
        }
        .background { Snowfall().ignoresSafeArea() }
    }

    private func doorButton(_ door: Int, page: ColoringPage, isOpen: Bool, canOpen: Bool, isToday: Bool,
                            year: Int, opened: Set<Int>) -> some View {
        // Read here: the keyframe closure below can't reach the view's main-actor state.
        let shaking = tooEarly == door && !reduceMotion
        return Button {
            guard !opening else { return }
            guard canOpen else {
                tooEarly = door
                shakes += 1
                UIImpactFeedbackGenerator(style: .soft).impactOccurred()
                return
            }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            if isOpen {
                onPick(page)
            } else {
                // The picture shows for a moment before the page opens.
                opening = true
                withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.5)) {
                    doorsRaw = SantaEdition.rawDoors(opened.union([door]), year: year)
                }
                ColorSpeaker.shared.say(page.title)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                    opening = false
                    onPick(page)
                }
            }
        } label: {
            ZStack {
                if isOpen {
                    RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white)
                    Group {
                        if let preview = artworkStore.latestPreview(for: page) {
                            Image(uiImage: preview).resizable().scaledToFit()
                        } else {
                            SVGThumbnailView(page: page)
                        }
                    }
                    .padding(8)
                } else {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(door.isMultiple(of: 2) ? Color(red: 0.75, green: 0.16, blue: 0.18) : Color(red: 0.08, green: 0.31, blue: 0.26))
                    Text(door, format: .number)
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white.opacity(canOpen ? 1 : 0.6))
                        .keyframeAnimator(initialValue: CGFloat(0), trigger: tooEarly == door ? shakes : 0) { number, x in
                            number.offset(x: shaking ? x : 0)
                        } keyframes: { _ in
                            LinearKeyframe(6, duration: 0.07)
                            LinearKeyframe(-6, duration: 0.1)
                            LinearKeyframe(4, duration: 0.1)
                            LinearKeyframe(0, duration: 0.08)
                        }
                }
            }
            .aspectRatio(0.86, contentMode: .fit)
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isToday ? Color.paletteYellow : .white.opacity(0.35), lineWidth: isToday ? 4 : 2)
            }
        }
        .buttonStyle(SquishButtonStyle())
        .hoverEffect(.lift)
        .accessibilityLabel(isOpen ? Text(verbatim: page.title) : Text("Door \(door)"))
        .accessibilityHint(canOpen ? Text(verbatim: "") : Text("Not yet! Come back on that day."))
        .accessibilityIdentifier("door\(door)")
    }
}
