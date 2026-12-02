import SwiftUI

/// Whether a grown-up has accepted the Privacy Policy and Terms of Use.
/// Bump `version` when either document changes in a way people must agree to again.
enum LegalConsent {
    static let version = "1"
    static let acceptedKey = "ColorBuddySwift.acceptedLegalVersion"

    static func isAccepted(_ stored: String) -> Bool {
        stored == version
    }

    static var hasAccepted: Bool {
        isAccepted(UserDefaults.standard.string(forKey: acceptedKey) ?? "")
    }
}

/// Shown the first time the app opens, before anything else: a picture that draws and paints itself
/// says hello, then the Privacy Policy and Terms of Use are accepted.
struct WelcomeView: View {
    let onAccept: () -> Void

    private enum Step: Int { case hello, consent }

    @State private var step = Step.hello
    @State private var accepted = false
    @State private var start = Date()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let wide = size.width > size.height
            let short = size.height < 500
            let layout = wide ? AnyLayout(HStackLayout(spacing: 20)) : AnyLayout(VStackLayout(spacing: 16))

            ZStack {
                layout {
                    if showsPicture(short: short) {
                        PaintedPicture(start: start, still: reduceMotion)
                            .aspectRatio(4 / 3, contentMode: .fit)
                            .rotationEffect(.degrees(step == .hello ? -2 : 0))
                            .frame(
                                maxWidth: wide ? size.width * 0.46 : 600,
                                maxHeight: wide ? .infinity : size.height * (step == .hello ? 0.5 : 0.22)
                            )
                    }
                    panel(short: short)
                        .frame(maxWidth: 520, maxHeight: wide || step != .hello ? max(640, size.height * 0.5) : nil)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(!accepted)

                if accepted && !reduceMotion {
                    ConfettiView(pace: 0.55).ignoresSafeArea().allowsHitTesting(false)
                    SparkleBurst()
                        .frame(width: 520, height: 520)
                        .frame(width: 1, height: 1)
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .background {
            ZStack {
                LibraryBackground()
                FloatingPaint(start: start, still: reduceMotion)
            }
            .ignoresSafeArea()
            .accessibilityHidden(true)
        }
        .task(id: accepted) {
            // A moment of confetti, then the library.
            guard accepted else { return }
            if !reduceMotion { try? await Task.sleep(for: .seconds(2.8)) }
            if !Task.isCancelled { onAccept() }
        }
    }

    /// The picture makes way for the words when there isn't room for both.
    private func showsPicture(short: Bool) -> Bool {
        if step == .hello { return !typeSize.isAccessibilitySize || !short }
        return !typeSize.isAccessibilitySize
    }

    @ViewBuilder
    private func panel(short: Bool) -> some View {
        switch step {
        case .hello:
            HelloStep(start: start) { go(.consent) }
                .transition(stepTransition)
        case .consent:
            ConsentStep(short: short) {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                withAnimation(.smooth) { accepted = true }
            }
            .welcomeCard()
            .transition(stepTransition)
        }
    }

    private var stepTransition: AnyTransition {
        reduceMotion ? .opacity : .asymmetric(
            insertion: .move(edge: .bottom).combined(with: .opacity),
            removal: .scale(scale: 0.92).combined(with: .opacity)
        )
    }

    private func go(_ next: Step) {
        withAnimation(reduceMotion ? .easeInOut(duration: 0.25) : .spring(response: 1.0, dampingFraction: 0.85)) {
            step = next
        }
        UIAccessibility.post(notification: .screenChanged, argument: nil)
    }
}

// MARK: - Steps

private struct HelloStep: View {
    let start: Date
    let onStart: () -> Void

    @State private var shown = false
    @State private var breathing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
        .task {
            // Coming back from the question, everything is simply there.
            let returning = Date().timeIntervalSince(start) > 3
            if !returning { try? await Task.sleep(for: .seconds(0.5)) }
            shown = true
            if !reduceMotion {
                withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true).delay(returning ? 0 : 2.5)) {
                    breathing = true
                }
            }
        }
    }

    private var content: some View {
        VStack(spacing: 14) {
            Text("Welcome to Mo the Painter")
                .font(.system(.largeTitle, design: .rounded).weight(.heavy))
                .accessibilityAddTraits(.isHeader)
                .modifier(PopIn(shown: shown, delay: 0))
            Button(action: onStart) { Text("Get Started") }
                .buttonStyle(PaintButtonStyle(color: .paletteYellow, ink: .welcomeInk))
                .scaleEffect(breathing ? 1.035 : 1)
                .padding(.top, 14)
                .modifier(PopIn(shown: shown, delay: 0.8))
        }
        .foregroundStyle(.white)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
    }
}

/// Springs a view up into place (a plain fade with Reduce Motion).
private struct PopIn: ViewModifier {
    let shown: Bool
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .scaleEffect(shown || reduceMotion ? 1 : 0.5)
            .offset(y: shown || reduceMotion ? 0 : 40)
            .opacity(shown ? 1 : 0)
            .animation(.spring(response: 1.1, dampingFraction: 0.75).delay(delay), value: shown)
    }
}

/// A web page the consent step links to.
private struct LegalDocument: Identifiable {
    let url: URL
    var id: URL { url }
}

private struct ConsentStep: View {
    let short: Bool
    let onAgree: () -> Void

    @State private var shown = false
    /// The document a grown-up is being asked to open; the links leave the app, so they ask first.
    @State private var asking: LegalDocument?
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 22) {
                    Text("Before you start")
                        .font(.system(.title, design: .rounded).weight(.heavy))
                        .accessibilityAddTraits(.isHeader)
                        .padding(.top, 24)

                    // On a short screen the documents come first, so they are never scrolled out of sight.
                    if short {
                        documents
                        promises
                    } else {
                        promises
                        documents
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            .scrollBounceBehavior(.basedOnSize)

            // Always in view, however much of the rest has to scroll.
            VStack(spacing: 12) {
                Button(action: onAgree) { Text("Agree and Continue") }
                    .buttonStyle(PaintButtonStyle(color: .appLavender, ink: .white))
                Text("By tapping Agree and Continue, you agree to the Privacy Policy and Terms of Use.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    // Clear of the button's lower edge, which is drawn outside its frame.
                    .padding(.top, 5)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 18)
        }
        .onAppear { shown = true }
        .sheet(item: $asking) { document in
            NavigationStack {
                ParentGateView {
                    asking = nil
                    openURL(document.url)
                }
                .navigationTitle("For grown-ups")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { asking = nil }
                    }
                }
            }
        }
    }

    private var promises: some View {
        VStack(alignment: .leading, spacing: 16) {
            promise("No data collected", systemName: "lock.fill", color: .paletteBlue, delay: 0.4)
            promise("No ads", systemName: "heart.fill", color: .palettePink, delay: 0.7)
            promise("Drawings stay on this device unless you save or share them", systemName: "photo.fill", color: .paletteGreen, delay: 1.0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var documents: some View {
        VStack(spacing: 0) {
            if let url = AppInfo.privacyPolicyURL {
                documentLink("Privacy Policy", systemName: "hand.raised.fill", url: url)
            }
            Divider().padding(.leading, 52)
            if let url = AppInfo.termsURL {
                documentLink("Terms of Use", systemName: "doc.text.fill", url: url)
            }
        }
        .background(Color.welcomeWell, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func promise(_ text: LocalizedStringKey, systemName: String, color: Color, delay: Double) -> some View {
        HStack(spacing: 12) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(color, in: Circle())
                .accessibilityHidden(true)
            Text(text)
                .font(.system(.body, design: .rounded).weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
        }
        .modifier(PopIn(shown: shown, delay: delay))
    }

    private func documentLink(_ title: LocalizedStringKey, systemName: String, url: URL) -> some View {
        Button { asking = LegalDocument(url: url) } label: {
            HStack(spacing: 14) {
                Image(systemName: systemName)
                    .font(.title3)
                    .foregroundStyle(Color.appLavender)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                Text(title)
                    .font(.system(.body, design: .rounded).weight(.semibold))
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(Color.appLavender)
                    .accessibilityHidden(true)
            }
            .padding(14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isLink)
    }
}

// MARK: - Styles

private extension Color {
    static let welcomeInk = Color(red: 0.17, green: 0.16, blue: 0.36)
    static let welcomeWell = Color(red: 0.94, green: 0.94, blue: 0.98)
}

private extension View {
    /// The white paper the grown-up's steps are on; the same in dark mode, like the drawing pages.
    func welcomeCard() -> some View {
        foregroundStyle(Color.welcomeInk)
            .background(.white, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
            .shadow(color: .black.opacity(0.2), radius: 16, y: 8)
            .environment(\.colorScheme, .light)
    }
}

/// A chunky button that presses down onto its own edge.
private struct PaintButtonStyle: ButtonStyle {
    let color: Color
    let ink: Color
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(.system(.title3, design: .rounded).weight(.heavy))
            .foregroundStyle(ink)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
            .padding(.vertical, 15)
            .frame(maxWidth: 380)
            .background(color, in: Capsule())
            .offset(y: pressed ? 4 : 0)
            .background {
                Capsule().fill(color).overlay(Capsule().fill(.black.opacity(0.22))).offset(y: 5)
            }
            // Flattened first, so the edge underneath doesn't show through the faded button.
            .compositingGroup()
            .opacity(isEnabled ? 1 : 0.45)
            .animation(.easeOut(duration: 0.12), value: pressed)
    }
}

// MARK: - Motion

/// Drops of the palette's paint drifting slowly behind everything.
private struct FloatingPaint: View {
    let start: Date
    let still: Bool

    private static let drops: [(x: Double, y: Double, radius: Double, color: Color)] = [
        (0.06, 0.12, 20, .paletteYellow), (0.93, 0.08, 14, .palettePink), (0.97, 0.45, 24, .paletteGreen),
        (0.03, 0.55, 15, .paletteBlue), (0.1, 0.92, 26, .palettePink), (0.9, 0.86, 18, .paletteYellow),
        (0.55, 0.96, 12, .paletteOrange), (0.5, 0.05, 10, .paletteGreen),
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: still)) { timeline in
            Canvas { context, size in
                let time = still ? 10 : timeline.date.timeIntervalSince(start)
                for (index, drop) in Self.drops.enumerated() {
                    let phase = Double(index) * 1.7
                    let grown = min(1, max(0, (time - Double(index) * 0.2) / 1.4))
                    let radius = drop.radius * (1 - pow(1 - grown, 3))
                    let x = drop.x * size.width + sin(time * 0.22 + phase) * 12
                    let y = drop.y * size.height + cos(time * 0.3 + phase) * 18
                    let circle = CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: circle), with: .color(drop.color))
                    let shine = CGRect(x: x - radius * 0.5, y: y - radius * 0.6, width: radius * 0.5, height: radius * 0.35)
                    context.fill(Path(ellipseIn: shine), with: .color(.white.opacity(0.45)))
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// A coloring page that draws its own outlines, is painted part by part by a flying brush, then comes
/// to life. With Reduce Motion it is simply the finished picture.
private struct PaintedPicture: View {
    let start: Date
    let still: Bool

    private struct Part {
        let path: Path
        let color: Color
        /// Where the brush touches down and the paint spreads from.
        let touch: CGPoint
    }

    private static let page = CGRect(x: 0, y: 0, width: 400, height: 300)
    private static let overhang: CGFloat = 90
    private static let drawStart = 0.6
    private static let paintStart = 3.4
    private static let perPart = 0.9
    private static var paintEnd: Double { paintStart + Double(parts.count) * perPart + 0.8 }

    /// Back to front, the order they are painted in.
    private static let parts: [Part] = {
        func circle(_ x: Double, _ y: Double, _ r: Double) -> Path {
            Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
        }
        func hill(_ left: Double, _ c1: CGPoint, _ c2: CGPoint, _ right: Double) -> Path {
            Path { p in
                p.move(to: CGPoint(x: -10, y: left))
                p.addCurve(to: CGPoint(x: 410, y: right), control1: c1, control2: c2)
                p.addLine(to: CGPoint(x: 410, y: 310))
                p.addLine(to: CGPoint(x: -10, y: 310))
                p.closeSubpath()
            }
        }
        func shape(_ points: [(Double, Double)]) -> Path {
            Path { p in
                p.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
                p.closeSubpath()
            }
        }
        func flower(_ x: Double, _ y: Double) -> Path {
            var path = Path()
            for petal in 0..<5 {
                let angle = Double(petal) / 5 * 2 * .pi - .pi / 2
                path.addPath(circle(x + cos(angle) * 11, y + sin(angle) * 11, 8))
            }
            return path
        }
        return [
            Part(path: Path(page), color: Color(red: 0.66, green: 0.87, blue: 1), touch: CGPoint(x: 190, y: 70)),
            Part(path: circle(328, 66, 30), color: .paletteYellow, touch: CGPoint(x: 328, y: 66)),
            Part(path: hill(190, CGPoint(x: 120, y: 110), CGPoint(x: 250, y: 220), 150),
                 color: Color(red: 0.42, green: 0.8, blue: 0.5), touch: CGPoint(x: 300, y: 190)),
            Part(path: hill(230, CGPoint(x: 130, y: 190), CGPoint(x: 280, y: 270), 215),
                 color: Color(red: 0.58, green: 0.86, blue: 0.42), touch: CGPoint(x: 60, y: 260)),
            Part(path: Path(CGRect(x: 72, y: 138, width: 100, height: 88)), color: Color(red: 1, green: 0.86, blue: 0.66), touch: CGPoint(x: 100, y: 180)),
            Part(path: shape([(56, 140), (122, 82), (188, 140)]), color: .paletteRed, touch: CGPoint(x: 122, y: 118)),
            Part(path: Path(roundedRect: CGRect(x: 126, y: 174, width: 30, height: 52), cornerRadius: 8), color: .palettePurple, touch: CGPoint(x: 141, y: 200)),
            Part(path: Path(roundedRect: CGRect(x: 86, y: 160, width: 28, height: 28), cornerRadius: 5), color: .paletteBlue, touch: CGPoint(x: 100, y: 174)),
            Part(path: Path(CGRect(x: 259, y: 168, width: 18, height: 64)), color: .paletteBrown, touch: CGPoint(x: 268, y: 205)),
            Part(path: circle(268, 142, 42), color: .paletteGreen, touch: CGPoint(x: 268, y: 142)),
            Part(path: flower(50, 264), color: .palettePink, touch: CGPoint(x: 50, y: 264)),
            Part(path: flower(212, 270), color: .paletteOrange, touch: CGPoint(x: 212, y: 270)),
            Part(path: flower(345, 262), color: .palettePurple, touch: CGPoint(x: 345, y: 262)),
        ]
    }()

    var body: some View {
        TimelineView(.animation(paused: still)) { timeline in
            let time = still ? Self.paintEnd + 1 : max(0, timeline.date.timeIntervalSince(start))
            Canvas { context, size in
                // The canvas is larger than the page, so the brush can reach past the paper.
                context.translateBy(x: Self.overhang, y: Self.overhang)
                context.scaleBy(x: (size.width - 2 * Self.overhang) / Self.page.width, y: (size.height - 2 * Self.overhang) / Self.page.height)
                // A little paper around the picture, like a page from the book.
                context.fill(Path(roundedRect: Self.page, cornerRadius: 22), with: .color(.white))
                var picture = context
                picture.translateBy(x: 12, y: 10)
                picture.scaleBy(x: 376.0 / 400, y: 280.0 / 300)
                picture.clip(to: Path(roundedRect: Self.page, cornerRadius: 14))
                paint(in: picture, time: time)
                if !still { brush(in: context, time: time) }
            }
            .padding(-Self.overhang)
        }
        // Outside the timeline, so the blur isn't worked out again on every frame.
        .background {
            GeometryReader { proxy in
                RoundedRectangle(cornerRadius: 22 * proxy.size.width / Self.page.width, style: .circular)
                    .fill(.white)
                    .shadow(color: .black.opacity(0.22), radius: 14, y: 8)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func ease(_ value: Double) -> Double {
        let x = min(1, max(0, value))
        return x * x * (3 - 2 * x)
    }

    private func paint(in context: GraphicsContext, time: Double) {
        let ink = Color(red: 0.13, green: 0.12, blue: 0.2)
        // 0 until the painting is done, then everything gently starts to move.
        let alive = ease((time - Self.paintEnd) / 2.5)

        for (index, part) in Self.parts.enumerated() {
            var layer = context
            if index == 1 { rays(in: context, time: time) }
            // The treetop and flowers sway once painted.
            if index >= 9 && !still {
                let base = CGPoint(x: part.touch.x, y: part.touch.y + (index == 9 ? 45 : 14))
                layer.translateBy(x: base.x, y: base.y)
                layer.rotate(by: .degrees(sin(time * 0.8 + Double(index)) * (index == 9 ? 2.5 : 9) * alive))
                layer.translateBy(x: -base.x, y: -base.y)
            }

            let spread = ease((time - Self.paintStart - Double(index) * Self.perPart) / 1.3)
            // What's behind a part never shows through before it is painted.
            let drawn = ease((time - Self.drawStart - Double(index) * 0.1) / 1.6)
            // A flower's outline goes under its petals, so only the outside of the five shows.
            func outline() {
                layer.stroke(drawn < 1 ? part.path.trimmedPath(from: 0, to: drawn) : part.path, with: .color(ink),
                             style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            }
            if index >= 10 && drawn > 0 { outline() }
            if drawn > 0 && index > 0 && spread < 1 { layer.fill(part.path, with: .color(.white.opacity(drawn))) }

            if spread >= 1 {
                layer.fill(part.path, with: .color(part.color))
            } else if spread > 0 {
                var fill = layer
                fill.clip(to: part.path)
                let bounds = part.path.boundingRect
                let reach = hypot(bounds.width, bounds.height) * spread
                fill.fill(
                    Path(ellipseIn: CGRect(x: part.touch.x - reach, y: part.touch.y - reach, width: reach * 2, height: reach * 2)),
                    with: .color(part.color)
                )
            }
            if index == 0 { cloud(in: context, time: time, ink: ink) }
            if index > 0 && index < 10 && drawn > 0 { outline() }
            if index >= 10 && spread > 0 {
                let radius = 7 * spread
                layer.fill(Path(ellipseIn: CGRect(x: part.touch.x - radius, y: part.touch.y - radius, width: radius * 2, height: radius * 2)),
                           with: .color(.paletteYellow))
            }
        }
        butterfly(in: context, time: time, shown: alive, ink: ink)
    }

    private func rays(in context: GraphicsContext, time: Double) {
        let grown = ease((time - Self.paintStart - Self.perPart) / 1.6)
        guard grown > 0 else { return }
        var layer = context
        layer.translateBy(x: 328, y: 66)
        layer.rotate(by: .radians(still ? 0 : time * 0.14))
        for ray in 0..<10 {
            let angle = Double(ray) / 10 * 2 * .pi
            layer.stroke(Path { p in
                p.move(to: CGPoint(x: cos(angle) * 38, y: sin(angle) * 38))
                p.addLine(to: CGPoint(x: cos(angle) * (38 + 13 * grown), y: sin(angle) * (38 + 13 * grown)))
            }, with: .color(.paletteOrange.opacity(grown)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        }
    }

    private func cloud(in context: GraphicsContext, time: Double, ink: Color) {
        let shown = ease((time - Self.drawStart) / 1.6)
        var layer = context
        layer.opacity = shown
        layer.translateBy(x: 190 + (still ? 0 : sin(time * 0.2) * 16), y: 52)
        // One outline around the three puffs: a larger dark shape under a white one.
        for (inset, color) in [(0.0, ink), (4.0, Color.white)] {
            for (x, y, r) in [(-28.0, 6.0, 20.0), (0.0, -4.0, 27.0), (28.0, 6.0, 20.0)] {
                let radius = r - inset
                layer.fill(Path(ellipseIn: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)), with: .color(color))
            }
        }
    }

    private func butterfly(in context: GraphicsContext, time: Double, shown: Double, ink: Color) {
        guard shown > 0 else { return }
        let t = still ? 1 : time - Self.paintEnd
        var layer = context
        layer.opacity = shown
        layer.translateBy(x: 205 + sin(t * 0.28) * 120, y: 150 + sin(t * 0.56) * 45)
        layer.rotate(by: .degrees(cos(t * 0.28) * 18))
        let flap = still ? 1 : 0.35 + 0.65 * abs(cos(t * 2.6))
        for side in [-1.0, 1.0] {
            var wing = layer
            wing.scaleBy(x: side * flap, y: 1)
            for (rect, color) in [(CGRect(x: 1, y: -16, width: 18, height: 18), Color.palettePink),
                                  (CGRect(x: 1, y: 0, width: 14, height: 14), Color.paletteYellow)] {
                wing.fill(Path(ellipseIn: rect), with: .color(color))
                wing.stroke(Path(ellipseIn: rect), with: .color(ink), lineWidth: 2.5)
            }
        }
        layer.fill(Path(roundedRect: CGRect(x: -2.5, y: -14, width: 5, height: 28), cornerRadius: 2.5), with: .color(ink))
    }

    /// The brush flies in, hops from part to part, then flies off.
    private func brush(in context: GraphicsContext, time: Double) {
        let t = time - Self.paintStart
        let count = Self.parts.count
        guard t > -0.7, time < Self.paintEnd + 1.5 else { return }

        let away = CGPoint(x: 480, y: -80)
        func stop(_ index: Int) -> CGPoint {
            guard index >= 0, index < count else { return away }
            let touch = Self.parts[index].touch
            return CGPoint(x: 12 + touch.x * 0.94, y: 10 + touch.y * 280 / 300)
        }
        // Arrives at a part just as its paint starts to spread.
        let position = (t + Self.perPart) / Self.perPart
        let next = min(count, max(0, Int(position.rounded(.down))))
        let step = next == count ? (position - Double(count)) / 2 : position - Double(next)
        let progress = ease(step)
        let from = stop(next - 1), to = stop(next)
        let tip = CGPoint(
            x: from.x + (to.x - from.x) * progress,
            y: from.y + (to.y - from.y) * progress - sin(progress * .pi) * 16
        )
        let color = Self.parts[min(count - 1, next)].color

        var layer = context
        layer.translateBy(x: tip.x, y: tip.y)
        layer.rotate(by: .degrees(35 + sin(time * 3) * 6))
        let handle = Path(roundedRect: CGRect(x: -6, y: -128, width: 12, height: 82), cornerRadius: 6)
        layer.fill(handle, with: .color(.softOrange))
        layer.stroke(handle, with: .color(.welcomeInk), lineWidth: 3)
        let band = Path(roundedRect: CGRect(x: -9, y: -54, width: 18, height: 20), cornerRadius: 3)
        layer.fill(band, with: .color(Color(white: 0.82)))
        layer.stroke(band, with: .color(.welcomeInk), lineWidth: 3)
        let bristles = Path { p in
            p.move(to: CGPoint(x: -9, y: -34))
            p.addCurve(to: .zero, control1: CGPoint(x: -18, y: -14), control2: CGPoint(x: -4, y: -8))
            p.addCurve(to: CGPoint(x: 9, y: -34), control1: CGPoint(x: 4, y: -8), control2: CGPoint(x: 18, y: -14))
            p.closeSubpath()
        }
        layer.fill(bristles, with: .color(color))
        layer.stroke(bristles, with: .color(.welcomeInk), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
    }
}

#Preview {
    WelcomeView {}
}
