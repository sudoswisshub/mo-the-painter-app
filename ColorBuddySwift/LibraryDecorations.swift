import SwiftUI

/// A heart on a page in Favorites.
/// "3 days in a row" with a flame, once an artist has colored two or more days running.
struct StreakPill: View {
    var body: some View {
        let days = DailyColoringTime.streak()
        if days >= 2 {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(Color(red: 1.0, green: 0.62, blue: 0.12))
                Text("\(days) days in a row")
                    .font(.system(.subheadline, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.black.opacity(0.16), in: Capsule())
            .accessibilityElement(children: .combine)
        }
    }
}

/// A white ring around a tile's drawing badge, filling up as more of the picture is colored.
/// Nothing for finished drawings (they get the star) or ones with no progress to show.
struct ProgressRing: View {
    let progress: Double?

    var body: some View {
        if let progress, progress > 0, progress < 1 {
            ZStack {
                Circle().stroke(.white.opacity(0.35), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .padding(-4)
            .accessibilityHidden(true)
        }
    }
}

struct FavoriteBadge: View {
    var body: some View {
        Image(systemName: "heart.fill")
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 32, height: 32)
            .background(Color.paletteRed, in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
            .accessibilityHidden(true)
    }
}

/// Sparkles on a page that came with the latest update, until it has been colored.
struct NewPageBadge: View {
    var body: some View {
        Image(systemName: "sparkles")
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 34, height: 34)
            .background(Color.palettePink, in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
            .accessibilityHidden(true)
    }
}

/// A sun on the day's page, gently pulsing (still when Reduce Motion is on).
struct PageOfTheDayBadge: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Image(systemName: "sun.max.fill")
            .font(.system(size: 18, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 34, height: 34)
            .background(Color(red: 1.0, green: 0.62, blue: 0.12), in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
            .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion)
            .accessibilityHidden(true)
    }
}

struct LibraryBackground: View {
    @AppStorage(SantaEdition.enabledKey) private var santaEdition = true
    /// In the evening the library turns into a quiet night sky (see `Evening`). Checked once a minute,
    /// so it changes over on its own.
    private static func isEvening(_ date: Date) -> Bool { Evening.isEvening(date) }
    private static let nightSky = Evening.nightSky

    var body: some View {
        TimelineView(.everyMinute) { context in
            let evening = Self.isEvening(context.date)
            let santa = santaEdition && SantaEdition.isSeason(context.date)
            GeometryReader { proxy in
                // The curves are drawn for a 760-point-wide screen and stretched to the real width.
                let scale = max(1, proxy.size.width / 760)
                shapes(evening: evening, santa: santa)
                    .frame(width: proxy.size.width / scale, height: proxy.size.height / scale)
                    .scaleEffect(scale, anchor: .topLeading)
            }
            .background(evening ? Self.nightSky : (santa ? SantaEdition.evergreen : Color.appLavender))
            .overlay {
                if santa { Snowfall() }
            }
            .animation(.easeInOut(duration: 1.5), value: evening)
        }
    }

    private func shapes(evening: Bool, santa: Bool) -> some View {
        ZStack {
            evening ? Self.nightSky : (santa ? SantaEdition.evergreen : Color.appLavender)

            if evening {
                NightStars()
            }

            Path { path in
                path.move(to: CGPoint(x: 0, y: 120))
                path.addCurve(to: CGPoint(x: 680, y: 40), control1: CGPoint(x: 190, y: 30), control2: CGPoint(x: 430, y: 70))
                path.addCurve(to: CGPoint(x: 760, y: 260), control1: CGPoint(x: 805, y: 16), control2: CGPoint(x: 820, y: 190))
                path.addCurve(to: CGPoint(x: 160, y: 330), control1: CGPoint(x: 560, y: 420), control2: CGPoint(x: 320, y: 260))
                path.addCurve(to: CGPoint(x: 0, y: 120), control1: CGPoint(x: 42, y: 385), control2: CGPoint(x: -70, y: 260))
            }
            .fill(Color.white.opacity(0.2))

            VStack {
                Spacer()

                Path { path in
                    path.move(to: CGPoint(x: 0, y: 80))
                    path.addCurve(to: CGPoint(x: 320, y: 55), control1: CGPoint(x: 95, y: 42), control2: CGPoint(x: 210, y: 38))
                    path.addCurve(to: CGPoint(x: 760, y: 40), control1: CGPoint(x: 470, y: 80), control2: CGPoint(x: 615, y: 78))
                    path.addLine(to: CGPoint(x: 760, y: 180))
                    path.addLine(to: CGPoint(x: 0, y: 180))
                    path.closeSubpath()
                }
                // A bank of snow in the Santa Edition.
                .fill(santa ? Color.white.opacity(0.3) : Color.black.opacity(0.12))
                .frame(height: 180)
            }
        }
    }
}

/// A moon and a scatter of stars for the evening library. The stars twinkle slowly, and hold still with Reduce Motion.
struct NightStars: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var twinkle = false

    /// Fixed spots on the 760-point-wide layout, so the sky looks the same every evening.
    private static let stars: [(x: CGFloat, y: CGFloat, size: CGFloat, group: Int)] = [
        (60, 60, 10, 0), (150, 140, 7, 1), (250, 40, 9, 0), (340, 110, 6, 1), (430, 30, 8, 0),
        (520, 150, 7, 1), (600, 90, 10, 0), (700, 170, 6, 1), (110, 260, 8, 1), (300, 230, 6, 0),
        (480, 260, 9, 1), (650, 300, 7, 0), (40, 400, 7, 0), (720, 420, 8, 1),
    ]

    var body: some View {
        ZStack(alignment: .topLeading) {
            Image(systemName: "moon.fill")
                .font(.system(size: 54))
                .foregroundStyle(Color(red: 1.0, green: 0.92, blue: 0.62))
                .shadow(color: Color(red: 1.0, green: 0.92, blue: 0.62).opacity(0.5), radius: 18)
                .position(x: 690, y: 70)
            ForEach(Self.stars.indices, id: \.self) { index in
                let star = Self.stars[index]
                Image(systemName: "sparkle")
                    .font(.system(size: star.size * 1.6))
                    .foregroundStyle(.white)
                    .opacity(reduceMotion ? 0.8 : (twinkle == (star.group == 0) ? 0.95 : 0.35))
                    .position(x: star.x, y: star.y)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) { twinkle = true }
        }
    }
}
