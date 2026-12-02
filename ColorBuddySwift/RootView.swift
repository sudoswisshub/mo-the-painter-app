import Observation
import SwiftUI

/// The drawing open on the coloring screen: an existing one, or a fresh id that is only saved once colored.
private struct ColoringSession: Identifiable {
    let id: UUID
    let page: ColoringPage
    let initialState: String?
}

struct RootView: View {
    /// A page this window was opened to show (its raw value). Cleared once opened, so a window
    /// that iPadOS restores later comes back where the artist left it, not on this page again.
    @Binding var pageToOpen: String?
    @State private var session: ColoringSession?
    @State private var galleryPage: ColoringPage?
    @State private var artworkStore = ArtworkStore.shared
    @AppStorage(BreakReminder.minutesKey) private var breakMinutes = 0.0
    /// Which version of the Privacy Policy and Terms of Use a grown-up accepted; none until the welcome is done.
    @AppStorage(LegalConsent.acceptedKey) private var acceptedLegal = ""
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Play time is counted once for the whole app, so another iPad window never starts it over.
    @State private var breakClock = BreakClock.shared
    /// Identifies this window to the break clock.
    @State private var windowID = UUID()
    @State private var showingBreakWarning = false
    /// Pages asked for by Siri, Shortcuts or Spotlight.
    @State private var externalRequests = ExternalPageRequests.shared
    @State private var together = ColorTogether.shared
    @State private var allowance = ColoringAllowance.shared
    @State private var unlimited = MoUnlimited.shared
    /// The week's pictures are used up and an artist asked for another, or for a saved one.
    @State private var showingLimit = false
    /// How menus further down ask for that screen.
    @State private var limitRequests = WeeklyLimitRequests()
    /// The page asked for then, opened if a grown-up subscribes.
    @State private var limitedPage: ColoringPage?
    /// Or the saved drawing that was locked.
    @State private var limitedArtwork: Artwork?

    var body: some View {
        screens
            // Outside `screens`, so the page gallery's sheet gets it too.
            .environment(limitRequests)
            .onChange(of: limitRequests.count) { showLimit() }
            // VoiceOver can't reach around the welcome to what it covers.
            .accessibilityHidden(!LegalConsent.isAccepted(acceptedLegal))
            .overlay(alignment: .top) {
                if showingBreakWarning && !breakClock.isOnBreak {
                    BreakWarningBanner()
                        .padding(.top, 14)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .onChange(of: breakClock.warnings) { showBreakWarning() }
            .overlay {
                if showingLimit {
                    WeeklyLimitView {
                        withAnimation(Self.screenChange) { hideLimit() }
                    }
                        .transition(.opacity)
                }
            }
            .onChange(of: unlimited.isActive) { _, active in
                guard active, showingLimit else { return }
                let page = limitedPage
                let artwork = limitedArtwork
                withAnimation(Self.screenChange) { hideLimit() }
                guard session == nil, !breakClock.isOnBreak else { return }
                if let artwork {
                    open(artwork)
                } else if let page {
                    startNew(page)
                }
            }
            .overlay {
                if breakClock.isOnBreak {
                    BreakTimeView(kind: breakClock.breakKind, onKeepColoring: breakClock.endBreak)
                        .transition(.opacity)
                }
            }
            // The welcome covers everything, in every window, until a grown-up has accepted.
            .overlay {
                if !LegalConsent.isAccepted(acceptedLegal) {
                    WelcomeView { withAnimation(.easeInOut(duration: 0.4)) { acceptedLegal = LegalConsent.version } }
                        .transition(.opacity)
                        .zIndex(10)
                }
            }
            .onChange(of: acceptedLegal) {
                openRequestedPage()
                openSharedPage()
                openExternalRequest()
            }
            .onAppear {
                breakClock.setWindow(windowID, inFront: scenePhase == .active)
                openRequestedPage()
                openSharedPage()
            }
            .onDisappear {
                breakClock.setWindow(windowID, inFront: false)
                if let session { allowance.closed(session.id) }
            }
            .onChange(of: pageToOpen) { openRequestedPage() }
            .onChange(of: scenePhase) { _, phase in
                breakClock.setWindow(windowID, inFront: phase == .active)
                if phase == .active {
                    allowance.rollOver()
                    Task { await unlimited.refresh() }
                }
                openSharedPage()
                openExternalRequest()
            }
            .onChange(of: externalRequests.pending) { openExternalRequest() }
            // A request that came in mid-drawing opens once the artist is back in the library.
            .onChange(of: session?.id) { openExternalRequest() }
            .onChange(of: artworkStore.trashed) { _, entries in
                // A grown-up can delete drawings from another iPad window while this canvas is open.
                if let session, entries.contains(where: { $0.id == session.id }) {
                    self.session = nil
                }
            }
            .onChange(of: breakClock.isOnBreak) { _, onBreak in
                if !onBreak { openSharedPage() }
                if onBreak {
                    galleryPage = nil
                } else if session != nil {
                    // The coloring screen's tune picks up where the break stopped it.
                    SoundEffects.shared.setMusicPlaying(true)
                } else {
                    openExternalRequest()
                }
            }
            .onChange(of: breakMinutes) {
                breakClock.restartCount()
            }
            .alert("Could not save drawings", isPresented: $artworkStore.saveFailed) {
                Button("Try Again") { artworkStore.retrySaving() }
                Button("OK", role: .cancel) { }
            } message: {
                Text("Ask a grown-up to free up storage, then try again. Keep the app open until your drawings are saved.")
            }
    }

    private func showBreakWarning() {
        withAnimation(.spring(duration: 0.5)) { showingBreakWarning = true }
        // Every window shows the banner; only one in front reads it out.
        if scenePhase == .active {
            UIAccessibility.post(notification: .announcement, argument: String(localized: "One more minute!"))
        }
        Task {
            try? await Task.sleep(for: .seconds(5))
            withAnimation(.easeInOut(duration: 0.4)) { showingBreakWarning = false }
        }
    }

    private var screens: some View {
        ZStack {
            if let session {
                ColoringView(
                    drawingID: session.id,
                    page: session.page,
                    initialArtworkState: session.initialState,
                    onArtworkStateChanged: { state in
                        artworkStore.setState(state, for: session.id, page: session.page)
                        // Listed means there is something on it.
                        if artworkStore.artworks.contains(where: { $0.id == session.id }) {
                            allowance.colored(session.id)
                        }
                    },
                    onPreviewChanged: { image in
                        artworkStore.setPreview(image, for: session.id)
                    },
                    onFinished: {
                        artworkStore.markFinished(session.id)
                        DailyColor.check(state: artworkStore.currentState(for: session.id))
                        StickerBook.shared.recordFinished(
                            session.page,
                            artworks: artworkStore.artworks,
                            withNumbers: UserDefaults.standard.bool(forKey: MagicColors.colorByNumberKey)
                        )
                    },
                    onProgressChanged: { progress in
                        artworkStore.setProgress(progress, for: session.id)
                    }
                ) {
                    withAnimation(Self.screenChange) { self.session = nil }
                }
                // A different drawing of the same page gets a fresh canvas.
                .id(session.id)
                // Leaving shrinks the drawing away while the library comes up beneath it.
                .transition(drawingTransition)
                .zIndex(1)
                // Marked as open, so no other window offers or opens this same drawing.
                .onAppear { OpenDrawings.shared.ids.insert(session.id) }
                .onDisappear { OpenDrawings.shared.ids.remove(session.id) }
                // With several windows open, the app switcher names each by the page it shows.
                .windowTitle(session.page.title)
            } else {
                ColoringLibraryView(
                    artworkStore: artworkStore,
                    onSelectPage: { page in
                        // Pages with drawings offer them first; an untouched page opens straight away.
                        if artworkStore.isStarted(page) {
                            galleryPage = page
                        } else {
                            startNew(page)
                        }
                    },
                    onOpenArtwork: open
                )
                .transition(libraryTransition)
            }
        }
        .onChange(of: together.sessionSerial) { openSharedPage() }
        .task { together.listen() }
        // Leaving the coloring screen ends this device's part in the shared picture.
        .onChange(of: session?.id) { old, _ in
            if let old {
                together.closed(old)
                allowance.closed(old)
            }
        }
        // Lets a screen underneath (the Art Show) pause while the break screen covers it.
        .environment(\.isOnBreak, breakClock.isOnBreak || showingLimit)
        .sheet(item: $galleryPage) { page in
            PageGalleryView(
                page: page,
                artworkStore: artworkStore,
                onNew: { startNew(page) },
                onOpen: open,
                onClose: { galleryPage = nil }
            )
            .presentationBackground(Evening.backdrop)
            .pageSizedSheet()
        }
    }

    private func openRequestedPage() {
        guard let id = pageToOpen, LegalConsent.isAccepted(acceptedLegal) else { return }
        pageToOpen = nil
        // A saved drawing ("Open in New Window" on a drawing), unless another window has it open.
        if let artworkID = OpenDrawings.artworkID(from: id) {
            guard let artwork = artworkStore.artworks.first(where: { $0.id == artworkID }) else { return }
            if OpenDrawings.shared.ids.contains(artworkID) {
                galleryPage = artwork.page
            } else {
                open(artwork)
            }
            return
        }
        guard let page = ColoringPage(rawValue: id) else { return }
        // The same as tapping the page's tile: its drawings first, if it has any.
        if artworkStore.isStarted(page) {
            galleryPage = page
        } else {
            startNew(page)
        }
    }

    /// Opens a page Siri, Shortcuts or Spotlight asked for, the same as tapping its tile. Only the window
    /// in front takes it, and only from the library: a drawing in progress is never swapped out.
    private func openExternalRequest() {
        guard externalRequests.pending != nil, LegalConsent.isAccepted(acceptedLegal), scenePhase == .active, session == nil, !breakClock.isOnBreak,
              let page = externalRequests.take() else { return }
        if artworkStore.isStarted(page) {
            galleryPage = page
        } else {
            startNew(page)
        }
    }

    /// Color Together: joining from FaceTime opens the shared page in the window in front, once it is
    /// in front and any break is over. Always a fresh drawing, so joining never changes a saved one.
    private func openSharedPage() {
        guard together.needsDrawing, LegalConsent.isAccepted(acceptedLegal), scenePhase == .active, !breakClock.isOnBreak,
              let page = together.pageID.flatMap(ColoringPage.init(rawValue:)) else { return }
        if let id = startNew(page) {
            together.join(with: id)
        } else {
            // Nothing left to color it on this week; don't ask again each time the app comes to the front.
            together.leave()
        }
    }

    private static let screenChange = Animation.smooth(duration: 0.45)

    private var drawingTransition: AnyTransition {
        reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity)
    }

    private var libraryTransition: AnyTransition {
        reduceMotion ? .opacity : .scale(scale: 1.06).combined(with: .opacity)
    }

    @discardableResult
    private func startNew(_ page: ColoringPage) -> UUID? {
        // A scanned page only exists with its drawing; there's no fresh copy to start.
        guard page != .scanned else { return nil }
        galleryPage = nil
        let id = UUID()
        guard allowance.begin(id, isGift: page == SantaEdition.todaysPage) else {
            showLimit(for: page)
            return nil
        }
        withAnimation(Self.screenChange) {
            session = ColoringSession(id: id, page: page, initialState: nil)
        }
        return id
    }

    private func showLimit(for page: ColoringPage? = nil) {
        galleryPage = nil
        limitedPage = page
        limitedArtwork = nil
        withAnimation(Self.screenChange) { showingLimit = true }
    }

    private func hideLimit() {
        showingLimit = false
        limitedPage = nil
        limitedArtwork = nil
    }

    private func showLimit(for artwork: Artwork) {
        showLimit()
        limitedArtwork = artwork
    }

    private func open(_ artwork: Artwork) {
        guard let page = artwork.page else { return }
        // Already open on another window's coloring screen: two windows editing one drawing
        // would overwrite each other's saves, so this window leaves it be.
        if OpenDrawings.shared.ids.contains(artwork.id) && session?.id != artwork.id {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            return
        }
        // The drawing already on this window's screen stays as it is.
        guard session?.id != artwork.id else { return }
        guard allowance.reopen(artwork.id) else {
            showLimit(for: artwork)
            return
        }
        galleryPage = nil
        withAnimation(Self.screenChange) {
            session = ColoringSession(id: artwork.id, page: page, initialState: artworkStore.state(for: artwork))
        }
    }
}

/// Sets the title of the window (scene) this view is in; nil clears it. UIKit shows it in the app switcher
/// and Stage Manager when an app has more than one window.
private struct WindowTitleSetter: UIViewRepresentable {
    let title: String?

    final class Probe: UIView {
        var title: String?
        override func didMoveToWindow() {
            super.didMoveToWindow()
            apply()
        }
        func apply() {
            window?.windowScene?.title = title
        }
    }

    func makeUIView(context: Context) -> Probe {
        let view = Probe()
        view.isUserInteractionEnabled = false
        view.isHidden = true
        return view
    }

    func updateUIView(_ view: Probe, context: Context) {
        view.title = title
        view.apply()
    }

    static func dismantleUIView(_ view: Probe, coordinator: ()) {
        view.window?.windowScene?.title = nil
    }
}

/// Time spent coloring since the last break, counted once for the whole app. With several iPad windows
/// (Split View, Stage Manager) they all share it: opening another window never starts the count over,
/// every window takes the break together, and the grown-up's answer in any of them ends it everywhere.
@MainActor
@Observable
final class BreakClock {
    static let shared = BreakClock()

    private(set) var isOnBreak = false
    /// A break after a stretch of coloring, or the end of today's coloring time.
    private(set) var breakKind = BreakKind.rest
    @ObservationIgnored private var warnedForDailyLimit: String?
    /// Goes up by one when a break is a minute away, so every window can show a heads-up.
    private(set) var warnings = 0
    @ObservationIgnored private var warnedThisRound = false
    /// In front, not on the break screen, since the last break.
    @ObservationIgnored private var playedSeconds: TimeInterval = 0
    @ObservationIgnored private var windowsInFront: Set<UUID> = []
    @ObservationIgnored private var lastTick = Date()
    /// When the last window in front went away; long enough away counts as the break itself.
    @ObservationIgnored private var awaySince: Date?
    @ObservationIgnored private var timer: Timer?

    private init() {}

    private var breakMinutes: Double {
        UserDefaults.standard.double(forKey: BreakReminder.minutesKey)
    }

    func setWindow(_ id: UUID, inFront: Bool) {
        let wasAway = windowsInFront.isEmpty
        if inFront {
            windowsInFront.insert(id)
        } else {
            windowsInFront.remove(id)
        }
        let now = Date()
        if wasAway && !windowsInFront.isEmpty {
            // Time away counts as the break itself; the end of the day's coloring only lifts tomorrow.
            if let away = awaySince, now.timeIntervalSince(away) >= BreakReminder.restSeconds, breakKind == .rest {
                endBreak()
            }
            awaySince = nil
            lastTick = now
            startTimer()
        } else if !wasAway && windowsInFront.isEmpty {
            tick()
            DailyColoringTime.save()
            awaySince = now
            timer?.invalidate()
            timer = nil
        }
    }

    func endBreak() {
        playedSeconds = 0
        warnedThisRound = false
        guard isOnBreak else { return }
        // A grown-up said keep going: today's limit doesn't come back until tomorrow.
        if breakKind == .doneForToday {
            DailyLimit.dismiss()
        }
        withAnimation(.easeInOut(duration: 0.4)) { isOnBreak = false }
    }

    /// A new break length starts counting from now.
    func restartCount() {
        playedSeconds = 0
        warnedThisRound = false
    }

    private func startTimer() {
        guard timer == nil else { return }
        // Scheduled on the main run loop, so it always fires on the main thread.
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func tick() {
        let now = Date()
        // A long gap (the app was suspended) never counts all at once.
        let elapsed = min(now.timeIntervalSince(lastTick), 5)
        lastTick = now
        // A new day (or a grown-up raising or turning off the limit) ends "All done for today" on its own.
        if isOnBreak && breakKind == .doneForToday {
            let limit = DailyLimit.minutes
            if limit == 0 || DailyColoringTime.today(at: now) < limit * 60 {
                withAnimation(.easeInOut(duration: 0.4)) { isOnBreak = false }
                breakKind = .rest
            }
        }
        if !windowsInFront.isEmpty && !isOnBreak {
            DailyColoringTime.add(max(0, elapsed), at: now)
            if checkDailyLimit(at: now) { return }
        }
        let minutes = breakMinutes
        guard minutes > 0, !windowsInFront.isEmpty, !isOnBreak else { return }
        playedSeconds += max(0, elapsed)
        // A minute's notice, so a break never cuts a picture off without warning.
        // Only for breaks long enough that the notice isn't most of the time.
        if !warnedThisRound && minutes * 60 >= 120 && playedSeconds >= minutes * 60 - 60 {
            warnedThisRound = true
            warnings += 1
        }
        if playedSeconds >= minutes * 60 {
            breakKind = .rest
            withAnimation(.easeInOut(duration: 0.6)) { isOnBreak = true }
            SoundEffects.shared.setMusicPlaying(false)
        }
    }

    /// Ends coloring for the day once today's total reaches the grown-ups' daily limit, with the same
    /// minute's notice a break gets. True when it just did.
    private func checkDailyLimit(at now: Date) -> Bool {
        let limit = DailyLimit.minutes
        guard limit > 0, !DailyLimit.isDismissed(at: now) else { return false }
        let today = DailyColoringTime.today(at: now)
        let day = DailyColoringTime.dayKey(for: now)
        if warnedForDailyLimit != day && limit * 60 >= 120 && today >= limit * 60 - 60 && today < limit * 60 {
            warnedForDailyLimit = day
            warnings += 1
        }
        guard today >= limit * 60 else { return false }
        breakKind = .doneForToday
        withAnimation(.easeInOut(duration: 0.6)) { isOnBreak = true }
        SoundEffects.shared.setMusicPlaying(false)
        return true
    }
}

enum BreakKind {
    case rest
    case doneForToday
}

/// The grown-ups' daily coloring limit, in minutes (0 is off). Once a grown-up keeps coloring past it,
/// it stays away for the rest of the day.
@MainActor
enum DailyLimit {
    static let minutesKey = "ColorBuddySwift.dailyLimitMinutes"
    private static let dismissedKey = "ColorBuddySwift.dailyLimitDismissedDay"
    static let choices: [Double] = [0, 15, 30, 60, 90, 120]

    static var minutes: Double {
        UserDefaults.standard.double(forKey: minutesKey)
    }

    static func isDismissed(at date: Date = .now) -> Bool {
        UserDefaults.standard.string(forKey: dismissedKey) == DailyColoringTime.dayKey(for: date)
    }

    static func dismiss(at date: Date = .now) {
        UserDefaults.standard.set(DailyColoringTime.dayKey(for: date), forKey: dismissedKey)
    }
}

/// The heads-up a minute before a break: a small moon and a few words, gone again in a moment.
/// It doesn't block anything, so the artist can finish the part they are coloring.
private struct BreakWarningBanner: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "moon.zzz.fill")
                .foregroundStyle(Color.paletteYellow)
            Text("One more minute!")
                .foregroundStyle(.white)
        }
        .font(.system(size: 20, weight: .heavy, design: .rounded))
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color(red: 0.22, green: 0.22, blue: 0.45).opacity(0.92), in: Capsule())
        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Time in the app each day (in front, not on the break screen), for the grown-ups area.
/// Today is kept as the day it belongs to plus seconds, so it starts from zero each morning;
/// when a new day starts, the old day's total moves into a short history of the last two weeks.
/// Only these totals are kept, on this device.
@MainActor
enum DailyColoringTime {
    private static let dayKey = "ColorBuddySwift.coloringDay"
    private static let secondsKey = "ColorBuddySwift.coloringSeconds"
    /// Earlier days' totals, by day.
    private static let historyKey = "ColorBuddySwift.coloringHistory"
    private static let historyDays = 60

    /// The day a date belongs to, as the app stores it.
    static func dayKey(for date: Date) -> String {
        day(of: date)
    }

    private static func day(of date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }

    /// Seconds not yet written, so the clock's once-a-second ticks don't each touch the disk.
    private static var unsaved: TimeInterval = 0

    static func add(_ seconds: TimeInterval, at date: Date = .now) {
        let defaults = UserDefaults.standard
        // A new day starts from zero; what was counted before midnight belongs to yesterday.
        if defaults.string(forKey: dayKey) != day(of: date) {
            archiveStoredDay(before: date)
            unsaved = 0
            defaults.set(day(of: date), forKey: dayKey)
            defaults.set(0.0, forKey: secondsKey)
        }
        unsaved += seconds
        if unsaved >= 30 { save() }
    }

    /// Writes what has been counted; also called when every window leaves the front.
    static func save() {
        guard unsaved > 0 else { return }
        let defaults = UserDefaults.standard
        defaults.set(defaults.double(forKey: secondsKey) + unsaved, forKey: secondsKey)
        unsaved = 0
    }

    /// Moves the stored day's total into the history, and lets days older than two weeks go.
    private static func archiveStoredDay(before date: Date) {
        let defaults = UserDefaults.standard
        var history = defaults.dictionary(forKey: historyKey) as? [String: Double] ?? [:]
        if let stored = defaults.string(forKey: dayKey) {
            let total = defaults.double(forKey: secondsKey) + unsaved
            if total > 0 { history[stored, default: 0] += total }
        }
        let kept = Set(recentDays(endingAt: date, count: historyDays).map { day(of: $0) })
        history = history.filter { kept.contains($0.key) }
        defaults.set(history, forKey: historyKey)
    }

    /// The last `count` days, oldest first, ending with the day of `date`.
    private static func recentDays(endingAt date: Date, count: Int) -> [Date] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        return (0..<count).reversed().compactMap { calendar.date(byAdding: .day, value: -$0, to: start) }
    }

    /// Days in a row with at least a minute of coloring, counted back from today. A day not colored yet
    /// today doesn't break it: the run up to yesterday still counts until midnight.
    static func streak(at date: Date = .now) -> Int {
        let days = lastDays(historyDays, at: date).reversed().map { $0.seconds >= 60 }
        let fromToday = days.prefix { $0 }.count
        return fromToday > 0 ? fromToday : days.dropFirst().prefix { $0 }.count
    }

    /// Seconds colored on each of the last `count` days, oldest first, today included.
    static func lastDays(_ count: Int, at date: Date = .now) -> [(day: Date, seconds: TimeInterval)] {
        let history = UserDefaults.standard.dictionary(forKey: historyKey) as? [String: Double] ?? [:]
        let todayKey = day(of: date)
        return recentDays(endingAt: date, count: count).map { day in
            let key = self.day(of: day)
            return (day, key == todayKey ? today(at: date) : history[key] ?? 0)
        }
    }

    static func today(at date: Date = .now) -> TimeInterval {
        let defaults = UserDefaults.standard
        guard defaults.string(forKey: dayKey) == day(of: date) else { return 0 }
        return defaults.double(forKey: secondsKey) + unsaved
    }
}

/// Drawings open on a coloring screen in any window. Two windows editing one drawing would
/// overwrite each other's saves, so a drawing open in one window isn't offered in another.
@MainActor
@Observable
final class OpenDrawings {
    static let shared = OpenDrawings()
    var ids: Set<UUID> = []
    private init() {}

    private static let prefix = "artwork:"

    /// The value a new window is opened with to show this drawing.
    static func windowValue(for artwork: Artwork) -> String {
        prefix + artwork.id.uuidString
    }

    static func artworkID(from value: String) -> UUID? {
        guard value.hasPrefix(prefix) else { return nil }
        return UUID(uuidString: String(value.dropFirst(prefix.count)))
    }
}

private struct IsOnBreakKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    /// True while the break reminder covers the app.
    var isOnBreak: Bool {
        get { self[IsOnBreakKey.self] }
        set { self[IsOnBreakKey.self] = newValue }
    }
}

extension View {
    func windowTitle(_ title: String?) -> some View {
        background(WindowTitleSetter(title: title).frame(width: 0, height: 0))
    }

    /// On iPad, a sheet the size of a page instead of the small form sheet, so drawings show bigger.
    @ViewBuilder
    func pageSizedSheet() -> some View {
        if #available(iOS 18.0, *) {
            presentationSizing(.page)
        } else {
            self
        }
    }
}
