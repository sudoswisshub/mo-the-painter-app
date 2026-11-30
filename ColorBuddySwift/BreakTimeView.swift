import SwiftUI

/// Shown over everything once the break reminder's time is up. Only a grown-up can wave it away.
struct BreakTimeView: View {
    var kind: BreakKind = .rest
    let onKeepColoring: () -> Void

    @State private var askingGrownUp = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var floating = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.16, green: 0.18, blue: 0.42), Color(red: 0.36, green: 0.33, blue: 0.66)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            TwinklingSky(twinkles: !reduceMotion)
                .ignoresSafeArea()

            VStack(spacing: 22) {
                Spacer()

                Image(systemName: kind == .rest ? "moon.zzz.fill" : "moon.stars.fill")
                    .font(.system(size: 110, weight: .bold))
                    .foregroundStyle(Color(red: 1.0, green: 0.86, blue: 0.42))
                    .shadow(color: .black.opacity(0.25), radius: 10, y: 6)
                    .offset(y: floating ? -10 : 10)
                    .accessibilityHidden(true)

                // Text values, not a ternary of string literals: that would pick the verbatim initializer
                // and skip the translations.
                (kind == .rest ? Text("Time for a break!") : Text("All done for today!"))
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)

                (kind == .rest
                    ? Text("Your pictures are saved. Come back and color later.")
                    : Text("Your pictures are saved. Come back tomorrow for more coloring!"))
                    .font(.system(.title3, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 460)

                Spacer()

                Button {
                    askingGrownUp = true
                } label: {
                    Label("Grown-ups", systemImage: "lock.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 22)
                        .frame(height: 48)
                        .background(Color.black.opacity(0.22), in: Capsule())
                }
                .buttonStyle(.plain)
                .hoverEffect(.highlight)
                .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
        }
        // Nothing underneath can be tapped while it shows.
        .contentShape(Rectangle())
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                floating = true
            }
        }
        .sheet(isPresented: $askingGrownUp) {
            NavigationStack {
                ParentGateView {
                    askingGrownUp = false
                    onKeepColoring()
                }
                .navigationTitle("Keep Coloring")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { askingGrownUp = false }
                    }
                }
            }
        }
        .accessibilityAddTraits(.isModal)
    }
}

/// Little stars scattered over the night sky, each slowly brightening and dimming in its own time.
/// They stay still, softly lit, with Reduce Motion on.
private struct TwinklingSky: View {
    let twinkles: Bool

    private struct Star {
        /// Where the star sits, as a fraction of the screen's width and height.
        let x: Double
        let y: Double
        let size: CGFloat
        /// Seconds from dim to bright.
        let period: Double
        let delay: Double
    }

    /// Mostly in the top half and along the sides, clear of the moon and the words.
    private static let stars: [Star] = [
        Star(x: 0.08, y: 0.07, size: 14, period: 1.6, delay: 0.0),
        Star(x: 0.22, y: 0.16, size: 9, period: 2.1, delay: 0.5),
        Star(x: 0.38, y: 0.06, size: 11, period: 1.8, delay: 1.1),
        Star(x: 0.63, y: 0.11, size: 8, period: 2.4, delay: 0.3),
        Star(x: 0.78, y: 0.05, size: 15, period: 1.7, delay: 0.8),
        Star(x: 0.92, y: 0.17, size: 10, period: 2.2, delay: 1.4),
        Star(x: 0.12, y: 0.31, size: 8, period: 2.6, delay: 0.2),
        Star(x: 0.88, y: 0.34, size: 12, period: 1.9, delay: 0.6),
        Star(x: 0.05, y: 0.52, size: 10, period: 2.3, delay: 1.2),
        Star(x: 0.95, y: 0.55, size: 9, period: 2.0, delay: 0.4),
        Star(x: 0.10, y: 0.74, size: 12, period: 1.8, delay: 0.9),
        Star(x: 0.91, y: 0.78, size: 8, period: 2.5, delay: 0.1),
        Star(x: 0.30, y: 0.88, size: 9, period: 2.2, delay: 1.3),
        Star(x: 0.72, y: 0.90, size: 11, period: 1.6, delay: 0.7),
    ]

    var body: some View {
        GeometryReader { proxy in
            ForEach(Self.stars.indices, id: \.self) { index in
                let star = Self.stars[index]
                TwinklingStar(size: star.size, period: star.period, delay: star.delay, twinkles: twinkles)
                    .position(x: proxy.size.width * star.x, y: proxy.size.height * star.y)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct TwinklingStar: View {
    let size: CGFloat
    let period: Double
    let delay: Double
    let twinkles: Bool

    @State private var bright = false

    var body: some View {
        Image(systemName: "sparkle")
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(Color(red: 1.0, green: 0.95, blue: 0.75))
            .opacity(twinkles ? (bright ? 0.95 : 0.2) : 0.6)
            .scaleEffect(twinkles && bright ? 1.15 : 0.75)
            .rotationEffect(.degrees(twinkles && bright ? 20 : 0))
            .onAppear {
                guard twinkles else { return }
                withAnimation(.easeInOut(duration: period).repeatForever(autoreverses: true).delay(delay)) {
                    bright = true
                }
            }
    }
}
