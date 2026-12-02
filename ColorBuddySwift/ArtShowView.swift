import SwiftUI

/// How long the Art Show keeps each drawing on screen. Normal is what it always did.
enum ArtShowSpeed: String, CaseIterable, Identifiable {
    case fast
    case normal
    case slow

    static let key = "ColorBuddySwift.artShowSpeed"

    var id: String { rawValue }

    var secondsPerSlide: Double {
        switch self {
        case .fast: 3
        case .normal: 5
        case .slow: 10
        }
    }

    var title: String {
        switch self {
        case .fast: String(localized: "Fast")
        case .normal: String(localized: "Normal")
        case .slow: String(localized: "Slow")
        }
    }
}

/// A full-screen slideshow of the artist's drawings: one at a time, big, drifting slowly, on a soft color.
/// Made for an iPad propped up on a stand (or shown on a TV with AirPlay). It never leaves the app,
/// so an artist can start it from My Art without the grown-ups question.
struct ArtShowView: View {
    struct Slide: Identifiable {
        let id: UUID
        let image: UIImage
        let title: String
    }

    let slides: [Slide]
    let onClose: () -> Void

    @State private var index = 0
    /// "Maya's Art Show" for the first moments, when a name is set.
    @State private var showingTitle = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.isOnBreak) private var isOnBreak
    /// The artist's name from the grown-ups area, shown like a gallery label when pictures are signed.
    @AppStorage(PictureSignature.nameKey) private var artistName = ""
    @AppStorage(PictureSignature.enabledKey) private var signsPictures = true

    /// How long each picture stays up; a grown-up picks it (see `ArtShowSpeed`).
    @AppStorage(ArtShowSpeed.key) private var speed = ArtShowSpeed.normal

    /// Long enough for a picture's Talking Pictures recording to finish.
    private var secondsPerSlide: Double {
        guard let id = currentSlideID else { return speed.secondsPerSlide }
        return max(speed.secondsPerSlide, VoiceNotes.shared.duration(of: id) + 1.5)
    }

    /// The picture on screen, once the title card has gone.
    private var currentSlideID: UUID? {
        guard !(showingTitle && showName != nil) else { return nil }
        return slides[safe: index]?.id
    }

    private static let backdrops: [Color] = [
        .appLavender, .palettePink, .paletteBlue, .paletteGreen, .softOrange, .palettePurple,
    ]

    var body: some View {
        GeometryReader { proxy in
            let wide = proxy.size.width > 700
            ZStack {
                Self.backdrops[index % Self.backdrops.count]
                    .ignoresSafeArea()
                    .animation(.easeInOut(duration: 0.8), value: index)

                if showingTitle, let name = showName {
                    VStack(spacing: 14) {
                        Image(systemName: "paintpalette.fill")
                            .font(.system(size: wide ? 80 : 60))
                            .foregroundStyle(.white)
                        Text("\(name)'s Art Show")
                            .font(.system(size: wide ? 56 : 36, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.5)
                    }
                    .padding(.horizontal, 30)
                    .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
                    .transition(.opacity.combined(with: .scale(scale: 1.08)))
                } else if let slide = slides[safe: index] {
                    ArtShowSlide(slide: slide, artist: artist, wide: wide, drifts: !reduceMotion, driftSeconds: secondsPerSlide + 1)
                        .id(slide.id)
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.94)))
                        .padding(.horizontal, wide ? 70 : 24)
                        .padding(.vertical, wide ? 60 : 70)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            // A tap on the title card goes straight to the first picture.
            if showingTitle && showName != nil {
                withAnimation(.easeInOut(duration: 0.5)) { showingTitle = false }
            } else {
                step(1)
            }
        }
        .task {
            guard showName != nil else { return }
            do { try await Task.sleep(for: .seconds(2.5)) } catch { return }
            withAnimation(.easeInOut(duration: 0.8)) { showingTitle = false }
        }
        .gesture(
            DragGesture(minimumDistance: 30).onEnded { drag in
                guard abs(drag.translation.width) > abs(drag.translation.height) else { return }
                step(drag.translation.width < 0 ? 1 : -1)
            }
        )
        .overlay(alignment: .topLeading) { closeButton }
        .overlay(alignment: .bottom) { pageDots }
        .background { keyboardControls }
        // Each picture gets its turn, then the next one comes; a tap or swipe restarts the wait.
        // The first picture's wait starts once the title card has gone.
        .task(id: TimerKey(index: index, paused: scenePhase != .active || isOnBreak || (showingTitle && showName != nil), seconds: secondsPerSlide)) {
            guard scenePhase == .active, !isOnBreak, !(showingTitle && showName != nil), slides.count > 1 else { return }
            do { try await Task.sleep(for: .seconds(secondsPerSlide)) } catch { return }
            guard !Task.isCancelled else { return }
            step(1)
        }
        // A tablet on a stand showing pictures shouldn't fall asleep halfway through.
        // The coloring screen's quiet tune plays along, when grown-ups have music turned on.
        .onAppear { setPlaying(scenePhase == .active && !isOnBreak) }
        .onDisappear {
            setPlaying(false)
            VoiceNotes.shared.stop()
        }
        // Each picture says what its artist recorded about it.
        .onChange(of: currentSlideID, initial: true) { _, id in
            VoiceNotes.shared.stop()
            guard let id, scenePhase == .active, !isOnBreak else { return }
            VoiceNotes.shared.play(id)
        }
        .onChange(of: scenePhase) { _, phase in setPlaying(phase == .active && !isOnBreak) }
        // The break screen stops the tune; it comes back with the pictures when the break ends.
        .onChange(of: isOnBreak) { _, onBreak in setPlaying(!onBreak && scenePhase == .active) }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Art Show"))
        .accessibilityValue(accessibilityValue)
        .accessibilityAddTraits(.isModal)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: step(1)
            case .decrement: step(-1)
            @unknown default: break
            }
        }
        .accessibilityAction(.escape, onClose)
        .accessibilityAction(named: Text("Close"), onClose)
    }

    /// Restarts the wait for the next picture when the picture changes or a break begins or ends.
    private struct TimerKey: Equatable {
        let index: Int
        let paused: Bool
        let seconds: Double
    }

    /// The name for the opening title card: any name given in the grown-ups area.
    private var showName: String? {
        let name = String(artistName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        return name.isEmpty ? nil : name
    }

    /// Nil unless pictures are signed and a name was given.
    private var artist: String? {
        let name = String(artistName.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        return signsPictures && !name.isEmpty ? name : nil
    }

    private var accessibilityValue: Text {
        let slide = slides[safe: index]
        var value = Text("Picture \(index + 1) of \(slides.count)")
        if let title = slide?.title, !title.isEmpty {
            value = value + Text(verbatim: ", ") + Text(verbatim: title)
        }
        if let artist {
            value = value + Text(verbatim: ", ") + Text("by \(artist)")
        }
        return value
    }

    /// Keeps the screen awake and the tune going while the show is in front; both stop together.
    private func setPlaying(_ playing: Bool) {
        UIApplication.shared.isIdleTimerDisabled = playing
        SoundEffects.shared.setMusicPlaying(playing)
    }

    private func step(_ offset: Int) {
        guard !slides.isEmpty else { return }
        withAnimation(.easeInOut(duration: reduceMotion ? 0.3 : 0.8)) {
            index = (index + offset + slides.count) % slides.count
        }
    }

    private var closeButton: some View {
        Button(action: onClose) {
            Image(systemName: "xmark")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(Color.black.opacity(0.22), in: Circle())
        }
        .buttonStyle(.plain)
        .roundHover()
        .keyboardShortcut(.cancelAction)
        .help("Close")
        .accessibilityLabel("Close")
        .padding(20)
    }

    /// Where the show is, for up to a dozen pictures; more than that would just be a smear of dots.
    @ViewBuilder
    private var pageDots: some View {
        if slides.count > 1 && slides.count <= 12 {
            HStack(spacing: 8) {
                ForEach(slides.indices, id: \.self) { position in
                    Circle()
                        .fill(.white.opacity(position == index ? 1 : 0.4))
                        .frame(width: position == index ? 11 : 8, height: position == index ? 11 : 8)
                }
            }
            .animation(.spring(duration: 0.3), value: index)
            .padding(.bottom, 26)
            .accessibilityHidden(true)
        }
    }

    /// Arrow keys on an iPad keyboard step through the pictures.
    private var keyboardControls: some View {
        ZStack {
            Button("Next") { step(1) }
                .keyboardShortcut(.rightArrow, modifiers: [])
            Button("Previous") { step(-1) }
                .keyboardShortcut(.leftArrow, modifiers: [])
            Button("Next") { step(1) }
                .keyboardShortcut(.space, modifiers: [])
        }
        .opacity(0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// One picture on its white card, slowly zooming in while it's on screen.
private struct ArtShowSlide: View {
    let slide: ArtShowView.Slide
    let artist: String?
    let wide: Bool
    let drifts: Bool
    let driftSeconds: Double

    @State private var zoomed = false

    var body: some View {
        VStack(spacing: wide ? 24 : 16) {
            Image(uiImage: slide.image)
                .resizable()
                .scaledToFit()
                .padding(wide ? 22 : 12)
                .background(.white, in: RoundedRectangle(cornerRadius: wide ? 30 : 20, style: .continuous))
                .shadow(color: .black.opacity(0.22), radius: 18, y: 10)
                .scaleEffect(zoomed ? 1.05 : 1)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if !slide.title.isEmpty || artist != nil {
                VStack(spacing: 4) {
                    if !slide.title.isEmpty {
                        Text(slide.title)
                            .font(.system(size: wide ? 36 : 24, weight: .heavy, design: .rounded))
                    }
                    if let artist {
                        Text("by \(artist)")
                            .font(.system(size: wide ? 22 : 16, weight: .semibold, design: .rounded))
                            .opacity(0.9)
                    }
                }
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
        }
        .onAppear {
            guard drifts else { return }
            withAnimation(.easeInOut(duration: driftSeconds)) { zoomed = true }
        }
    }
}

private extension Array {
    subscript(safe position: Int) -> Element? {
        indices.contains(position) ? self[position] : nil
    }
}
