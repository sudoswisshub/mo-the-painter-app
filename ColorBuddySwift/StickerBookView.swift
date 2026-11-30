import Observation
import SwiftUI

/// Every sticker, earned ones in full color and the rest as grey outlines with how to earn them.
struct StickerBookView: View {
    let onClose: () -> Void

    @State private var book = StickerBook.shared
    /// The new stickers as the book opened; they keep their tag while it stays open.
    @State private var freshOnOpen = StickerBook.shared.unseen
    @State private var appeared = false
    /// An earned sticker shown big after a tap.
    @State private var spotlight: Sticker?
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isRoomy: Bool {
        horizontalSizeClass == .regular && verticalSizeClass == .regular
    }

    private var columns: [GridItem] {
        isRoomy
            ? [GridItem(.adaptive(minimum: 170, maximum: 220), spacing: 26)]
            : [GridItem(.adaptive(minimum: 120, maximum: 160), spacing: 18)]
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(PictureSignature.name.isEmpty ? String(localized: "Sticker Book") : String(localized: "\(PictureSignature.name)'s Sticker Book"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .font(.system(.title, design: .rounded).weight(.heavy))
                        .foregroundStyle(.white)
                    Text("\(book.earned.count) of \(Sticker.allCases.count)")
                        .font(.system(.headline, design: .rounded))
                        .foregroundStyle(.white.opacity(0.8))
                        .accessibilityLabel(Text("\(book.earned.count) of \(Sticker.allCases.count) stickers"))
                }

                Spacer()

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
                .help("Close")
                .accessibilityLabel("Close")
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)
            .padding(.bottom, 12)

            ScrollView {
                LazyVGrid(columns: columns, spacing: isRoomy ? 26 : 18) {
                    ForEach(Array(Sticker.allCases.enumerated()), id: \.element) { index, sticker in
                        StickerCard(
                            sticker: sticker,
                            isEarned: book.earned.contains(sticker),
                            isNew: freshOnOpen.contains(sticker),
                            earnedOn: book.earnedDates[sticker],
                            progress: book.earned.contains(sticker) ? nil : sticker.progress(in: ArtworkStore.shared.artworks),
                            size: isRoomy ? 110 : 80
                        )
                        // A tap reads the card out: the sticker's name, or how to earn it.
                        .contentShape(Rectangle())
                        .onTapGesture {
                            ColorSpeaker.shared.say(book.earned.contains(sticker) ? sticker.title : sticker.hint, whenAsked: true)
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            if book.earned.contains(sticker) {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { spotlight = sticker }
                            }
                        }
                        // New stickers pop in one after another as the book opens.
                        .scaleEffect(freshOnOpen.contains(sticker) && !appeared && !reduceMotion ? 0.3 : 1)
                        .animation(
                            .spring(response: 0.5, dampingFraction: 0.55).delay(Double(index) * 0.04 + 0.2),
                            value: appeared
                        )
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
        }
        .background(Evening.backdrop.ignoresSafeArea())
        .overlay {
            if let spotlight {
                StickerSpotlight(sticker: spotlight, earnedOn: book.earnedDates[spotlight]) {
                    withAnimation(.easeOut(duration: 0.25)) { self.spotlight = nil }
                }
                .transition(.opacity)
            }
        }
        .task {
            book.markAllSeen()
            // Let the sheet slide up first, so the new stickers are seen popping in.
            try? await Task.sleep(for: .milliseconds(250))
            appeared = true
            if !freshOnOpen.isEmpty {
                SoundEffects.shared.playCelebration()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
        }
    }
}

private struct StickerCard: View {
    let sticker: Sticker
    let isEarned: Bool
    let isNew: Bool
    var earnedOn: Date?
    /// For a sticker still to come that takes several steps: how far along it is.
    var progress: (done: Int, goal: Int)?
    let size: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                if isEarned {
                    // A die-cut sticker: a white border around a colored disc.
                    Circle()
                        .fill(.white)
                        .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
                    Circle()
                        .fill(sticker.color.gradient)
                        .padding(size * 0.06)
                    Image(systemName: sticker.symbolName)
                        .font(.system(size: size * 0.42, weight: .bold))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.15), radius: 1, y: 1)
                        .symbolEffect(.bounce, options: .nonRepeating, value: isNew && !reduceMotion)
                } else {
                    Circle()
                        .strokeBorder(.white.opacity(0.55), style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
                    Image(systemName: sticker.symbolName)
                        .font(.system(size: size * 0.38, weight: .bold))
                        .foregroundStyle(.white.opacity(0.35))
                }
            }
            .frame(width: size, height: size)
            .rotationEffect(.degrees(isEarned ? tilt : 0))
            .overlay(alignment: .topTrailing) {
                if isNew {
                    Text("New!")
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.paletteRed, in: Capsule())
                        .overlay(Capsule().stroke(.white, lineWidth: 2))
                        .offset(x: 10, y: -4)
                }
            }

            Text(isEarned ? sticker.title : sticker.hint)
                .font(.system(isEarned ? .headline : .subheadline, design: .rounded).weight(isEarned ? .heavy : .semibold))
                .foregroundStyle(isEarned ? .white : .white.opacity(0.75))
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)

            if !isEarned, let progress, progress.done > 0 {
                VStack(spacing: 4) {
                    ProgressView(value: Double(progress.done), total: Double(progress.goal))
                        .tint(.white)
                        .frame(maxWidth: size)
                    Text("\(progress.done) of \(progress.goal)")
                        .font(.system(.caption2, design: .rounded).weight(.bold))
                        .foregroundStyle(.white.opacity(0.8))
                }
            }

            if isEarned, let earnedOn {
                Text(earnedOn.formatted(.dateTime.month(.abbreviated).day()))
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white.opacity(0.75))
            }

            // The stamp that comes with it: in color once earned, a faint promise until then.
            if let stamp = sticker.unlockedStamp {
                Label {
                    isEarned ? Text("New stamp!") : Text("Unlocks a stamp")
                } icon: {
                    Image(systemName: stamp.symbolName)
                }
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(isEarned ? Color.appLavender : .white.opacity(0.6))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(isEarned ? AnyShapeStyle(.white) : AnyShapeStyle(.white.opacity(0.12)), in: Capsule())
            }
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(.white.opacity(isEarned ? 0.16 : 0.08), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isEarned ? Text(sticker.title) : Text("Not yet: \(sticker.hint)"))
        .accessibilityHint(sticker.unlockedStamp.map { isEarned ? Text("Comes with the \($0.title) stamp") : Text("Unlocks the \($0.title) stamp") } ?? Text(""))
        .accessibilityValue(isNew ? Text("New!") : Text(""))
    }

    /// A slight, fixed tilt per sticker, so the page looks hand-stuck rather than printed.
    private var tilt: Double {
        let index = Sticker.allCases.firstIndex(of: sticker) ?? 0
        return [-6, 4, -3, 7, -5, 3, -7, 5][index % 8]
    }
}

/// A greeting over the library when a sticker has just been earned. Tapping it opens the book.
struct NewStickerBanner: View {
    let sticker: Sticker
    let onOpen: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: onOpen) {
            HStack(spacing: 12) {
                Image(systemName: sticker.symbolName)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(sticker.color.gradient, in: Circle())
                    .overlay { if !reduceMotion { Glint() } }
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    // Every few seconds the sticker gives a happy little wiggle.
                    .keyframeAnimator(initialValue: 0.0, repeating: !reduceMotion) { icon, angle in
                        icon.rotationEffect(.degrees(angle))
                    } keyframes: { _ in
                        LinearKeyframe(0, duration: 1.6)
                        CubicKeyframe(-14, duration: 0.12)
                        CubicKeyframe(12, duration: 0.14)
                        CubicKeyframe(-8, duration: 0.12)
                        CubicKeyframe(5, duration: 0.1)
                        CubicKeyframe(0, duration: 0.1)
                    }
                VStack(alignment: .leading, spacing: 0) {
                    Text("New sticker!")
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                    Text(sticker.title)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .opacity(0.85)
                    if let stamp = sticker.unlockedStamp {
                        Label("New stamp!", systemImage: stamp.symbolName)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .opacity(0.85)
                    }
                }
                .foregroundStyle(Color.appLavender)
            }
            .padding(.leading, 10)
            .padding(.trailing, 22)
            .padding(.vertical, 10)
            .background(.white, in: Capsule())
            .shadow(color: .black.opacity(0.2), radius: 10, y: 5)
        }
        .buttonStyle(SquishButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Opens the sticker book")
    }
}

/// One earned sticker, big, with confetti: a moment to admire it. A tap anywhere puts it back.
private struct StickerSpotlight: View {
    let sticker: Sticker
    let earnedOn: Date?
    let onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popped = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            if !reduceMotion {
                ConfettiView()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
            VStack(spacing: 16) {
                ZStack {
                    // Rays of light turning slowly behind the sticker, like a prize being shown off.
                    SunRays(turning: !reduceMotion)
                        .frame(width: 440, height: 440)
                        .opacity(popped || reduceMotion ? 1 : 0)
                    Circle().fill(.white).shadow(color: .black.opacity(0.25), radius: 10, y: 6)
                    Circle().fill(sticker.color.gradient).padding(12)
                    Image(systemName: sticker.symbolName)
                        .font(.system(size: 96, weight: .bold))
                        .foregroundStyle(.white)
                        .symbolEffect(.bounce, value: popped)
                }
                .frame(width: 220, height: 220)
                .rotationEffect(.degrees(popped || reduceMotion ? 0 : -25))
                .scaleEffect(popped || reduceMotion ? 1 : 0.4)

                Text(sticker.title)
                    .font(.system(.largeTitle, design: .rounded).weight(.heavy))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.2), radius: 3, y: 2)
                if let earnedOn {
                    Text(earnedOn.formatted(date: .long, time: .omitted))
                        .font(.system(.headline, design: .rounded))
                        .foregroundStyle(.white.opacity(0.85))
                }
            }
            .padding(24)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onClose)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.escape, onClose)
        .task {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { popped = true }
            SoundEffects.shared.play(.stamp)
        }
    }
}

/// Soft rays fanning out from the middle, turning slowly.
private struct SunRays: View {
    let turning: Bool
    @State private var angle = 0.0

    var body: some View {
        RaysShape(count: 14)
            .fill(
                RadialGradient(
                    colors: [.white.opacity(0.55), .white.opacity(0)],
                    center: .center,
                    startRadius: 60,
                    endRadius: 220
                )
            )
            .rotationEffect(.degrees(angle))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear {
                guard turning else { return }
                withAnimation(.linear(duration: 24).repeatForever(autoreverses: false)) { angle = 360 }
            }
    }
}

private struct RaysShape: Shape {
    let count: Int

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let radius = min(rect.width, rect.height) / 2
        let step = 2 * Double.pi / Double(count)
        var path = Path()
        for ray in 0..<count {
            let start = Double(ray) * step
            path.move(to: center)
            path.addArc(center: center, radius: radius, startAngle: .radians(start), endAngle: .radians(start + step / 2), clockwise: false)
            path.closeSubpath()
        }
        return path
    }
}

/// A band of light sweeping across a round badge now and then, like light catching a shiny sticker.
private struct Glint: View {
    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            LinearGradient(colors: [.clear, .white.opacity(0.75), .clear], startPoint: .leading, endPoint: .trailing)
                .frame(width: width * 0.45)
                .rotationEffect(.degrees(20))
                .keyframeAnimator(initialValue: -1.0, repeating: true) { band, position in
                    band.offset(x: position * width * 1.2)
                } keyframes: { _ in
                    LinearKeyframe(-1, duration: 2.0)
                    CubicKeyframe(1.4, duration: 0.55)
                }
        }
        .clipShape(Circle())
        .allowsHitTesting(false)
    }
}
