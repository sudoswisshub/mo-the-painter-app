import Charts
import StoreKit
import SwiftUI
import UniformTypeIdentifiers

/// Settings and links for parents, behind a multiplication question the youngest can't answer.
/// Apple asks for a gate like this in front of anything that leaves a family app.
struct GrownUpsView: View {
    let artworkStore: ArtworkStore

    @Environment(\.dismiss) private var dismiss
    @State private var unlocked = false

    var body: some View {
        NavigationStack {
            Group {
                if unlocked {
                    ParentAreaView(artworkStore: artworkStore)
                } else {
                    ParentGateView {
                        withAnimation { unlocked = true }
                    }
                }
            }
            .navigationTitle("For grown-ups")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

struct ParentGateView: View {
    let onPass: () -> Void

    @State private var first = Int.random(in: 3...9)
    @State private var second = Int.random(in: 3...9)
    @State private var typed = ""
    @State private var missed = false

    private let columns = Array(repeating: GridItem(.fixed(76), spacing: 14), count: 3)

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Color.appLavender)
                    .padding(.top, 24)

                Text("Ask a grown-up")
                    .font(.system(.title2, design: .rounded).weight(.bold))

                Text("What is \(first) × \(second)?")
                    .font(.system(.title3, design: .rounded))

                Text(verbatim: typed.isEmpty ? "–" : typed)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .frame(width: 160, height: 60)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .accessibilityLabel(Text("Answer"))
                    .accessibilityValue(Text(verbatim: typed))

                if missed {
                    Text("That's not right. Try this one.")
                        .font(.callout)
                        .foregroundStyle(.red)
                }

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(1...9, id: \.self) { digit in
                        digitButton(digit)
                    }
                    keyButton(systemName: "delete.left", label: "Delete", action: deleteDigit)
                    digitButton(0)
                    keyButton(systemName: "checkmark", label: "Check answer", action: check)
                }
                .padding(.bottom, 24)
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func digitButton(_ digit: Int) -> some View {
        Button {
            guard typed.count < 3 else { return }
            typed.append(String(digit))
        } label: {
            Text(verbatim: String(digit))
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .frame(width: 76, height: 60)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func keyButton(systemName: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 24, weight: .semibold))
                .frame(width: 76, height: 60)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }

    private func deleteDigit() {
        if !typed.isEmpty {
            typed.removeLast()
        }
    }

    private func check() {
        guard !typed.isEmpty else { return }
        if Int(typed) == first * second {
            onPass()
        } else {
            // A new question each miss, so guessing through the answers doesn't work.
            missed = true
            typed = ""
            first = Int.random(in: 3...9)
            second = Int.random(in: 3...9)
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }
}

private struct ParentAreaView: View {
    let artworkStore: ArtworkStore

    @AppStorage(SoundEffects.enabledKey) private var soundEnabled = false
    @AppStorage(ColorSpeaker.enabledKey) private var speakColorNames = true
    @AppStorage(SoundEffects.musicKey) private var backgroundMusic = false
    @AppStorage(SoundEffects.tuneKey) private var tune = MusicTune.gentle
    @AppStorage(SoundEffects.musicVolumeKey) private var musicVolume = MusicVolume.normal
    @AppStorage(SoundEffects.eveningLullabyKey) private var eveningLullaby = false
    @AppStorage(ArtShowSpeed.key) private var artShowSpeed = ArtShowSpeed.normal
    /// The few seconds of the picked tune played as a preview.
    @State private var tunePreview: Task<Void, Never>?
    @AppStorage(ToolbarMetrics.biggerKey) private var biggerButtons = false
    @AppStorage(PictureSignature.enabledKey) private var signPictures = true
    @AppStorage(PictureSignature.nameKey) private var artistName = ""
    @AppStorage(PictureFrame.key) private var pictureFrame = PictureFrame.none
    @State private var unlimited = MoUnlimited.shared
    @State private var managingSubscription = false
    /// The color filled most across all drawings, worked out when the grown-ups area opens.
    @State private var favoriteColor: (color: Color, name: String?)?
    @AppStorage(PencilSettings.pencilOnlyKey) private var pencilOnly = false
    @AppStorage(SantaEdition.enabledKey) private var santaEdition = true
    @AppStorage(MagicColors.enabledKey) private var magicColorsOn = true
    @AppStorage(ColorCatcher.enabledKey) private var colorCatcherOn = false
    @AppStorage(VoiceNotes.enabledKey) private var talkingPictures = false
    @AppStorage(ColorTogether.enabledKey) private var colorTogether = false
    @State private var showingScanner = false
    @AppStorage(ToolbarMetrics.leftHandedKey) private var leftHanded = false
    @AppStorage(PaintHaptics.enabledKey) private var paintHaptics = true
    @AppStorage("ColorBuddySwift.boldLines") private var boldLines = false
    @AppStorage(PencilSettings.doubleTapUndoKey) private var doubleTapUndoes = false
    @AppStorage(BreakReminder.minutesKey) private var breakMinutes = 0.0
    @AppStorage(DailyLimit.minutesKey) private var dailyLimit = 0.0
    @State private var confirmingDeleteAll = false
    @State private var confirmingStickerReset = false
    @State private var importingBackup = false
    @State private var restoringBackup = false
    /// What restoring a backup did, shown in an alert.
    @State private var restoreMessage: String?
    @State private var stickerBook = StickerBook.shared
    @Environment(\.openURL) private var openURL

    /// "25 min", or "1 hr, 5 min" once there's an hour.
    private var coloredTodayText: Text {
        let minutes = (DailyColoringTime.today() / 60).rounded(.down)
        let units: Set<Duration.UnitsFormatStyle.Unit> = minutes >= 60 ? [.hours, .minutes] : [.minutes]
        return Text(Duration.seconds(minutes * 60),
                    format: .units(allowed: units, width: .abbreviated, zeroValueUnits: .show(length: 1)))
    }

    /// Drawings changed in the last week; each edit moves a drawing's date forward.
    private var recentlyColoredCount: Int {
        let weekAgo = Date.now.addingTimeInterval(-7 * 24 * 60 * 60)
        return artworkStore.artworks.filter { $0.updated >= weekAgo }.count
    }

    /// Different pages with at least one drawing, not counting the blank page.
    private var pagesColoredCount: Int {
        Set(artworkStore.artworks.compactMap(\.page).filter { $0 != .blank && $0 != .scanned }).count
    }

    private var coloringPageCount: Int {
        ColoringPage.allCases.filter { $0 != .blank && $0.isAvailable }.count
    }

    /// Plays the newly picked tune for a few seconds, so a grown-up can hear it without opening a page.
    private func previewTune() {
        tunePreview?.cancel()
        SoundEffects.shared.setMusicPlaying(true)
        tunePreview = Task {
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            SoundEffects.shared.setMusicPlaying(false)
        }
    }

    /// Reads a backup file picked in Files and adds what it holds. Nothing already here is replaced.
    /// A backup holds a picture of every drawing, so reading and checking it happens away from the main thread.
    private func restoreBackup(from result: Result<URL, Error>) {
        guard case .success(let url) = result, !restoringBackup else { return }
        restoringBackup = true
        Task {
            let backup = await Task.detached(priority: .userInitiated) { () -> ArtworkStore.Backup? in
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                guard let data = try? Data(contentsOf: url) else { return nil }
                return ArtworkStore.readBackup(data)
            }.value
            restoringBackup = false
            guard let backup else {
                restoreMessage = String(localized: "That file isn't a Mo the Painter backup.")
                return
            }
            let added = artworkStore.restore(backup)
            if let stickers = backup.stickers { StickerBook.shared.restore(stickers) }
            if let favorites = backup.favorites { ArtworkStore.restoreFavorites(favorites) }
            restoreMessage = added == 0
                ? String(localized: "Every drawing in that backup is already here.")
                : String(localized: "Added \(added) drawings.")
        }
    }

    var body: some View {
        List {
            #if DEBUG
            Section("Debug") {
                Toggle("Pretend not subscribed", isOn: $unlimited.debugPretendFree)
                Toggle("Pretend subscribed (Pro)", isOn: $unlimited.debugPretendPro)
            }
            #endif
            Section {
                if unlimited.isActive {
                    LabeledContent {
                        Text("On")
                    } label: {
                        Label { Text(verbatim: "Mo Unlimited") } icon: { Image(systemName: "infinity") }
                    }
                    Button("Manage Subscription") { managingSubscription = true }
                } else {
                    NavigationLink {
                        PaywallView()
                    } label: {
                        Label { Text(verbatim: "Mo Unlimited") } icon: { Image(systemName: "infinity") }
                    }
                    LabeledContent("New pictures left this week") {
                        WeeklyPaintDrops()
                    }
                }
            }

            Section {
                NavigationLink {
                    FeatureGuideView()
                } label: {
                    Label("What Mo Can Do", systemImage: "sparkles")
                }
            }

            Section {
                Toggle("Play sounds", isOn: $soundEnabled)
                Toggle("Say color names", isOn: $speakColorNames)
                    .disabled(!soundEnabled)
                Toggle("Background music", isOn: $backgroundMusic)
                    .disabled(!soundEnabled)
                if backgroundMusic && soundEnabled {
                    Picker("Tune", selection: $tune) {
                        ForEach(MusicTune.allCases) { tune in
                            Text(tune.title).tag(tune)
                        }
                    }
                    .onChange(of: tune) { previewTune() }
                    Toggle("Lullaby in the evening", isOn: $eveningLullaby)
                        .onChange(of: eveningLullaby) { previewTune() }
                    Picker("Music volume", selection: $musicVolume) {
                        ForEach(MusicVolume.allCases) { volume in
                            Text(volume.title).tag(volume)
                        }
                    }
                    .onChange(of: musicVolume) { previewTune() }
                }
            } header: {
                Text("Sounds")
            } footer: {
                Text("Picking a color says its name, in this iPad's language, to help learn colors.")
                    + Text(verbatim: " ")
                    + Text("Pictures and stickers say their names too.")
                    + Text(verbatim: " ")
                    + Text("Background music plays a quiet tune while coloring.")
            }

            if PencilSettings.isAvailable {
                Section {
                    Toggle("Draw only with Apple Pencil", isOn: $pencilOnly)
                    Toggle("Double-tap Apple Pencil to undo", isOn: $doubleTapUndoes)
                } header: {
                    Text("Apple Pencil")
                } footer: {
                    Text("Once Apple Pencil touches the page, fingers move and zoom the picture instead of drawing, so a resting hand leaves no marks. Fingers can still fill with the paint bucket.")
                        + Text(verbatim: " ")
                        + Text("Without the undo switch, double-tap does what the iPad's Apple Pencil settings say.")
                }
            }

            Section {
                Toggle("Add name and date", isOn: $signPictures)
                TextField("Artist's name (optional)", text: $artistName)
                    .textInputAutocapitalization(.words)
                    .autocorrectionDisabled()
                    .disabled(!signPictures)
                FramePicker(selection: $pictureFrame)
            } header: {
                Text("Saved pictures")
            } footer: {
                Text("Shown under pictures saved to Photos. The name stays on this device.")
                    + Text(verbatim: " ")
                    + Text("Enter a name to get a My Name page in the Draw group, in big letters to color.")
                    + Text(verbatim: " ")
                    + Text("A frame goes around each picture saved with Done.")
            }

            if UIApplication.shared.supportsAlternateIcons {
                Section {
                    AppIconPicker()
                } header: {
                    Text("App icon")
                } footer: {
                    Text("Changes Mo the Painter's icon on the Home Screen.")
                }
            }

            Section {
                Picker("Speed", selection: $artShowSpeed) {
                    ForEach(ArtShowSpeed.allCases) { speed in
                        Text(speed.title).tag(speed)
                    }
                }
            } header: {
                Text("Art Show")
            } footer: {
                Text("How long each drawing stays on screen in the Art Show slideshow.")
            }

            Section {
                Toggle("Bigger buttons", isOn: $biggerButtons)
                Toggle("Bold lines", isOn: $boldLines)
                if UIDevice.current.userInterfaceIdiom == .phone {
                    Toggle("Gentle taps while coloring", isOn: $paintHaptics)
                }
                Toggle("Magic colors button", isOn: $magicColorsOn)
                Toggle("Paint tools on the left", isOn: $leftHanded)
            } header: {
                Text("Coloring screen")
            } footer: {
                Text("Makes the coloring tools bigger and easier for small hands to tap.")
                    + Text(verbatim: " ")
                    + Text("The magic wand colors every part that's still white in one tap.")
                    + Text(verbatim: " ")
                    + Text("Shake the device for a surprise color.")
                    + Text(verbatim: " ")
                    + Text("Bold lines make the outlines thicker, easier to see and to color inside.")
                    + Text(verbatim: " ")
                    + Text("For left-handed artists, the paint tools can sit on the left in landscape.")
                    + Text(verbatim: " ")
                    + Text("To use a color again, touch and hold it on the picture.")
                    + Text(verbatim: " ")
                    + Text("Touch and hold a color in the palette for lighter and darker shades.")
            }

            Section {
                if ColorCatcher.hasCamera {
                    Toggle("Color Catcher", isOn: $colorCatcherOn)
                }
                Toggle("Talking Pictures", isOn: $talkingPictures)
            } header: {
                Text("Camera and microphone")
            } footer: {
                Text("Color Catcher adds a camera button to the palette: point it at something and catch its color. Only one spot in the middle of the picture is looked at, and nothing is saved or sent anywhere.")
                    + Text(verbatim: " ")
                    + Text("Talking Pictures adds a microphone button to finished pictures, for up to 15 seconds about each one. Recordings stay on this device, play in the Art Show and Color World, and are included in backups.")
            }

            Section {
                Toggle("Color Together", isOn: $colorTogether)
            } header: {
                Text("Coloring with family")
            } footer: {
                Text("During a FaceTime call, a SharePlay button on the coloring screen lets everyone on the call color the same picture at the same time. Fills are shared; brush strokes stay on each device. It only works with people already on the call.")
            }

            Section {
                Picker("Break reminder", selection: $breakMinutes) {
                    ForEach(BreakReminder.choices, id: \.self) { minutes in
                        if minutes == 0 {
                            Text("Off").tag(minutes)
                        } else {
                            Text("\(Int(minutes)) minutes").tag(minutes)
                        }
                    }
                    // A value set some other way (a fraction of a minute) still shows as chosen.
                    if !BreakReminder.choices.contains(breakMinutes) {
                        Text(Duration.seconds(breakMinutes * 60), format: .units(allowed: [.minutes, .seconds], width: .wide))
                            .tag(breakMinutes)
                    }
                }
                Picker("Daily limit", selection: $dailyLimit) {
                    ForEach(DailyLimit.choices, id: \.self) { minutes in
                        if minutes == 0 {
                            Text("Off").tag(minutes)
                        } else {
                            Text(Duration.seconds(minutes * 60), format: .units(allowed: [.hours, .minutes], width: .wide)).tag(minutes)
                        }
                    }
                }
            } header: {
                Text("Breaks")
            } footer: {
                Text("After this much coloring, Mo the Painter asks for a break. Pictures are saved, and a grown-up can answer a question to keep going.")
                    + Text(verbatim: " ")
                    + Text("The daily limit ends coloring for the day once today's time adds up to it.")
            }

            Section {
                NavigationLink {
                    ChoosePicturesView()
                } label: {
                    Label("Choose Pictures", systemImage: "checklist")
                }
            } header: {
                Text("Pictures")
            } footer: {
                Text("Hide pictures you don't want shown yet, like ones that might be too spooky.")
            }

            Section {
                Toggle("Santa Edition", isOn: $santaEdition)
            } footer: {
                Text("From December 1 to 26, snow falls in the library and Santa's Calendar has a picture to color each day. The Christmas pictures stay in Holidays all year; hide them in Choose Pictures.")
            }

            Section("Paper") {
                NavigationLink {
                    PrintPagesView()
                } label: {
                    Label("Print a Page", systemImage: "printer")
                }
            }

            Section {
                // Read when the grown-ups area opens; it isn't needed to the second.
                LabeledContent("Colored today") {
                    coloredTodayText
                }
                // Days in a row with a minute of coloring; a day not colored yet today doesn't break it.
                let streak = DailyColoringTime.streak()
                if streak > 0 {
                    LabeledContent("Days in a row") {
                        Text(streak, format: .number)
                    }
                }
                ColoringWeekChart(days: DailyColoringTime.lastDays(7))
            } header: {
                Text("Coloring Time")
            } footer: {
                Text("Time in Mo the Painter each day this week, not counting breaks. It's only kept on this device.")
            }

            Section {
                Button {
                    showingScanner = true
                } label: {
                    Label("Scan My Drawing", systemImage: "doc.viewfinder")
                }
            } footer: {
                Text("Turn a drawing on paper into a page to color in the app, with parts to fill. It appears in My Art.")
            }

            Section("Drawings") {
                LabeledContent("Saved drawings") {
                    Text(artworkStore.artworks.count, format: .number)
                }

                if let favorite = favoriteColor {
                    LabeledContent("Favorite color") {
                        HStack(spacing: 8) {
                            if let name = favorite.name {
                                Text(name)
                            }
                            Circle()
                                .fill(favorite.color)
                                .frame(width: 22, height: 22)
                                .overlay(Circle().stroke(.black.opacity(0.15), lineWidth: 1))
                        }
                    }
                    .accessibilityElement(children: .combine)
                }

                if !artworkStore.artworks.isEmpty {
                    LabeledContent("Finished") {
                        Text(artworkStore.artworks.filter(\.isFinished).count, format: .number)
                    }

                    LabeledContent("Colored in the last 7 days") {
                        Text(recentlyColoredCount, format: .number)
                    }

                    LabeledContent("Pages colored") {
                        Text("\(pagesColoredCount) of \(coloringPageCount)")
                    }
                }

                NavigationLink {
                    SharePicturesView(artworkStore: artworkStore)
                } label: {
                    Label("Share Pictures", systemImage: "square.and.arrow.up")
                }
                .disabled(artworkStore.artworks.isEmpty)

                // A copy of every drawing and sticker in one file, to keep or to move to a new device.
                ShareLink(item: DrawingsBackup(store: artworkStore), preview: SharePreview(DrawingsBackup.fileName, image: Image(systemName: "externaldrive.fill"))) {
                    Label("Back Up Drawings", systemImage: "externaldrive.fill")
                }
                .disabled(artworkStore.artworks.isEmpty)

                Button {
                    importingBackup = true
                } label: {
                    Label("Restore from a Backup", systemImage: "arrow.down.doc.fill")
                }
                .disabled(restoringBackup)

                NavigationLink {
                    RecentlyDeletedView(artworkStore: artworkStore)
                } label: {
                    LabeledContent {
                        if !artworkStore.trashed.isEmpty {
                            Text(artworkStore.trashed.count, format: .number)
                        }
                    } label: {
                        Label("Recently Deleted", systemImage: "trash")
                    }
                }

                Button("Delete All Drawings", role: .destructive) {
                    confirmingDeleteAll = true
                }
                .disabled(artworkStore.artworks.isEmpty)
            }

            Section {
                LabeledContent("Stickers earned") {
                    Text("\(stickerBook.earned.count) of \(Sticker.allCases.count)")
                }
                NavigationLink {
                    PrintCertificatesView()
                } label: {
                    Label("Print a Certificate", systemImage: "rosette")
                }
                .disabled(stickerBook.earned.isEmpty)
                Button("Start Sticker Book Over", role: .destructive) {
                    confirmingStickerReset = true
                }
                .disabled(stickerBook.earned.isEmpty)
            } header: {
                Text("Sticker Book")
            } footer: {
                Text("Finishing pictures with Done earns stickers. Deleting a drawing doesn't take a sticker away.")
            }

            Section("Privacy") {
                Text("Mo the Painter doesn't collect any data. Drawings stay on this device unless someone taps Done to add one to Photos, or you share one from here.")
                    .font(.callout)

                if let url = AppInfo.privacyPolicyURL {
                    Link("Privacy Policy", destination: url)
                }
                if let url = AppInfo.termsURL {
                    Link("Terms of Use", destination: url)
                }
            }

            Section("Help") {
                if let url = AppInfo.supportURL {
                    Link("Questions and Answers", destination: url)
                }
                if let url = AppInfo.supportMailURL {
                    Button("Contact Support") { openURL(url) }
                }
                Text(verbatim: AppInfo.supportEmail)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }

            Section {
                LabeledContent("Version") {
                    Text(verbatim: AppInfo.version)
                }
                NavigationLink("Open-Source Licenses") {
                    OpenSourceLicensesView()
                }
            }
        }
        .task {
            favoriteColor = await FavoriteColor.find(in: artworkStore)
        }
        .onDisappear {
            if tunePreview != nil {
                tunePreview?.cancel()
                SoundEffects.shared.setMusicPlaying(false)
            }
        }
        .fileImporter(isPresented: $importingBackup, allowedContentTypes: [.json]) { result in
            restoreBackup(from: result)
        }
        .alert("Restore", isPresented: Binding(get: { restoreMessage != nil }, set: { if !$0 { restoreMessage = nil } })) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(restoreMessage ?? "")
        }
        .manageSubscriptionsSheet(isPresented: $managingSubscription)
        .sheet(isPresented: $showingScanner) {
            ScanDrawingView(artworkStore: artworkStore) { showingScanner = false }
        }
        .alert("Delete all drawings?", isPresented: $confirmingDeleteAll) {
            Button("Delete All", role: .destructive) {
                artworkStore.moveAllToTrash()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Every drawing moves to Recently Deleted, where you can bring it back for 30 days.")
        }
        .alert("Start the sticker book over?", isPresented: $confirmingStickerReset) {
            Button("Start Over", role: .destructive) {
                stickerBook.reset(keeping: artworkStore.artworks)
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Stickers earned by drawings still on this device stay.")
        }
    }
}

/// The fill color an artist uses most, across every saved drawing. Effects count as their base color,
/// so blue glitter is blue. Only fills are counted; brush strokes vary too much in size to compare.
enum FavoriteColor {
    @MainActor
    static func find(in store: ArtworkStore) async -> (color: Color, name: String?)? {
        var counts: [String: Int] = [:]
        for paint in await store.allFillPaints() {
            // "glitter:#3D7AF5" counts as #3D7AF5; the rainbow has no single color.
            let hex = String(paint.split(separator: ":").last ?? "").uppercased()
            guard hex.hasPrefix("#"), hex.count == 7 else { continue }
            counts[hex, default: 0] += 1
        }
        // Fewer than a handful of fills isn't much of a favorite yet. A tie goes to the same color every time,
        // rather than whichever the dictionary happens to list last.
        guard let top = counts.max(by: { $0.value != $1.value ? $0.value < $1.value : $0.key > $1.key }),
              top.value >= 5, let color = Color(hex: top.key) else { return nil }
        let name = ColoringView.palette.first { $0.color.hexString == top.key }?.name
        return (color, name)
    }
}

/// The frames as small sample pictures, so a grown-up sees each one before picking it.
private struct FramePicker: View {
    @Binding var selection: PictureFrame

    /// A tiny stand-in drawing: a sun over a hill, framed once per frame and kept.
    private static let previews: [PictureFrame: UIImage] = {
        let size = CGSize(width: 120, height: 90)
        let sample = UIGraphicsImageRenderer(size: size).image { context in
            UIColor(red: 0.62, green: 0.82, blue: 1, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor(red: 0.40, green: 0.78, blue: 0.45, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: -30, y: 55, width: 180, height: 80)).fill()
            UIColor(red: 1, green: 0.82, blue: 0.25, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(x: 78, y: 12, width: 26, height: 26)).fill()
        }
        return Dictionary(uniqueKeysWithValues: PictureFrame.allCases.map { ($0, $0.apply(to: sample)) })
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Frame")
            ScrollView(.horizontal) {
                HStack(spacing: 14) {
                    ForEach(PictureFrame.allCases) { frame in
                        Button {
                            selection = frame
                        } label: {
                            VStack(spacing: 6) {
                                Image(uiImage: Self.previews[frame] ?? UIImage())
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 76, height: 62)
                                    .padding(4)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(selection == frame ? Color.accentColor : .clear, lineWidth: 3)
                                    }
                                Text(frame.title)
                                    .font(.caption)
                                    .foregroundStyle(selection == frame ? .primary : .secondary)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(frame.title))
                        .accessibilityAddTraits(selection == frame ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
        }
    }
}
