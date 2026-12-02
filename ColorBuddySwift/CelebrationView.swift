import SwiftUI

/// Shown after a finished picture is saved: confetti, a big star and a short message.
/// Tapping anywhere (or waiting a moment) calls onFinish.
struct CelebrationView: View {
    /// The finished picture, shown like a photo pinned up; the star stands in without one.
    var picture: UIImage? = nil
    let onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false
    @State private var finished = false
    /// A different cheer each time, so finishing never feels the same twice in a row.
    @State private var cheer = CelebrationView.nextCheer()

    @MainActor private static var lastCheer: String?

    @MainActor private static func nextCheer() -> String {
        let pick = cheers.filter { $0 != lastCheer }.randomElement() ?? String(localized: "Great job!")
        lastCheer = pick
        return pick
    }

    static var cheers: [String] {
        [
            String(localized: "Great job!"),
            String(localized: "Wonderful!"),
            String(localized: "Beautiful!"),
            String(localized: "You did it!"),
            String(localized: "Amazing!"),
            String(localized: "Hooray!"),
            String(localized: "Fantastic!"),
            String(localized: "So colorful!"),
            String(localized: "Super work!"),
        ]
    }

    /// Stickers this picture just earned, shown under the message.
    @State private var stickers = StickerBook.shared.justEarned()
    /// This picture completed the daily color challenge.
    @State private var usedTodaysColor = DailyColor.justCompleted

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()

            if !reduceMotion {
                ConfettiView()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                // Sparkles flying out from behind the card, once.
                // The burst is wider than a phone, so it is given no layout size of its own (the
                // 1 point frame); at 520 points it would stretch this stack and push the card off-center.
                SparkleBurst()
                    .frame(width: 520, height: 520)
                    .frame(width: 1, height: 1)
                    .allowsHitTesting(false)
            }

            VStack(spacing: 14) {
                if let picture {
                    Image(uiImage: picture)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 220, maxHeight: 200)
                        .padding(8)
                        .background(.white)
                        .shadow(color: .black.opacity(0.22), radius: 6, y: 4)
                        .rotationEffect(.degrees(appeared && !reduceMotion ? -4 : 0))
                        .overlay(alignment: .topTrailing) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 34, weight: .bold))
                                .foregroundStyle(Color.paletteYellow)
                                .shadow(color: .black.opacity(0.2), radius: 3, y: 2)
                                .offset(x: 16, y: -16)
                        }
                        .accessibilityHidden(true)
                } else {
                    Image(systemName: "star.fill")
                        .font(.system(size: 64, weight: .bold))
                        .foregroundStyle(Color.paletteYellow)
                        .shadow(color: .black.opacity(0.18), radius: 4, y: 3)
                }

                Text(cheer)
                    .font(.system(.largeTitle, design: .rounded).weight(.heavy))
                    .foregroundStyle(Color.appLavender)

                Text("Your picture is in the Photos app.")
                    .font(.system(.headline, design: .rounded))
                    .foregroundStyle(.black.opacity(0.6))
                    .multilineTextAlignment(.center)

                if usedTodaysColor {
                    Label("You used today's color!", systemImage: "sun.max.fill")
                        .font(.system(.headline, design: .rounded).weight(.heavy))
                        .foregroundStyle(Color(red: 0.95, green: 0.55, blue: 0.08))
                }

                if !stickers.isEmpty {
                    VStack(spacing: 8) {
                        (stickers.count == 1 ? Text("You got a sticker!") : Text("You got \(stickers.count) stickers!"))
                            .font(.system(.title3, design: .rounded).weight(.heavy))
                            .foregroundStyle(Color.palettePurple)
                        HStack(spacing: 10) {
                            // Room for a few; a big first finish can earn more at once.
                            ForEach(stickers.prefix(4)) { sticker in
                                Image(systemName: sticker.symbolName)
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 52, height: 52)
                                    .background(sticker.color.gradient, in: Circle())
                                    .overlay(Circle().stroke(.white, lineWidth: 3))
                                    .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
                                    .rotationEffect(.degrees(appeared || reduceMotion ? 0 : -40))
                                    .scaleEffect(appeared || reduceMotion ? 1 : 0.2)
                            }
                        }
                    }
                    .padding(.top, 6)
                }
            }
            .padding(.horizontal, 36)
            .padding(.vertical, 30)
            .background(.white, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
            .shadow(color: .black.opacity(0.2), radius: 16, y: 8)
            .padding(24)
            .scaleEffect(appeared || reduceMotion ? 1 : 0.6)
            .opacity(appeared ? 1 : 0)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: finish)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Goes back to the pictures")
        .task {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) {
                appeared = true
            }
            SoundEffects.shared.playCelebration()
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            if let sticker = stickers.first {
                // After the chime, so the two don't talk over each other.
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                    ColorSpeaker.shared.say(String(localized: "New sticker!") + " " + sticker.title)
                }
            }
            UIAccessibility.post(
                notification: .announcement,
                argument: cheer + " " + String(localized: "Your picture is in the Photos app.")
                    + stickers.map { " " + String(localized: "New sticker!") + " " + $0.title }.joined()
            )

            // Cancelled when the view goes away; only an uninterrupted wait leaves on its own.
            // A little longer when there are new stickers to look at.
            if (try? await Task.sleep(for: .seconds(stickers.isEmpty ? 3.5 : 5))) != nil {
                finish()
            }
        }
    }

    private func finish() {
        guard !finished else { return }
        finished = true
        onFinish()
    }
}

/// Paper confetti falling from the top, drawn in one Canvas so it stays cheap on older iPads.
struct ConfettiView: View {
    private struct Piece {
        let x: CGFloat
        let delay: Double
        let speed: CGFloat
        let sway: CGFloat
        let phase: Double
        let spin: Double
        let flip: Double
        let size: CGSize
        let color: Color
    }

    private static let colors: [Color] = [
        .paletteBlue, .palettePink, .palettePurple, .paletteYellow,
        .paletteGreen, .paletteOrange, .paletteRed, .softOrange
    ]

    /// How fast the paper falls; 1 is the celebration after a picture.
    var pace = 1.0

    @State private var start = Date()
    @State private var pieces: [Piece] = (0..<90).map { _ in
        Piece(
            x: .random(in: 0...1),
            delay: .random(in: 0...0.8),
            speed: .random(in: 120...260),
            sway: .random(in: 10...36),
            phase: .random(in: 0...(2 * .pi)),
            spin: .random(in: -6...6),
            flip: .random(in: 4...10),
            size: CGSize(width: .random(in: 8...14), height: .random(in: 12...20)),
            color: ConfettiView.colors.randomElement() ?? .paletteYellow
        )
    }

    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                let elapsed = timeline.date.timeIntervalSince(start) * pace
                for piece in pieces {
                    let time = elapsed - piece.delay
                    guard time > 0 else { continue }

                    // Falls with a little gravity and sways side to side.
                    let y = -30 + piece.speed * time + 160 * time * time
                    guard y < size.height + 40 else { continue }
                    let x = piece.x * size.width + piece.sway * sin(time * 3 + piece.phase)

                    var pieceContext = context
                    pieceContext.translateBy(x: x, y: y)
                    pieceContext.rotate(by: .radians(piece.spin * time))
                    // Squashing one axis makes the paper look like it is flipping over.
                    pieceContext.scaleBy(x: max(0.15, abs(cos(time * piece.flip))), y: 1)
                    let rect = CGRect(
                        x: -piece.size.width / 2,
                        y: -piece.size.height / 2,
                        width: piece.size.width,
                        height: piece.size.height
                    )
                    pieceContext.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(piece.color))
                }
            }
        }
    }
}
