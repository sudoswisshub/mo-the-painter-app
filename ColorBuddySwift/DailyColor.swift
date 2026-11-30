import SwiftUI

/// Today's color: one of the palette's first eight, the same all day on every device.
/// Finishing a picture that uses it ticks the day off; three days earn the Color Hunter sticker.
@MainActor
enum DailyColor {
    private static let daysKey = "ColorBuddySwift.dailyColorDays"

    /// The palette swatch for a day.
    static func swatch(on date: Date = .now) -> PaletteColor {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0
        let choices = Array(ColoringView.palette.prefix(8))
        // A different color from yesterday's, cycling with a step that visits all eight.
        return choices[(day * 3) % choices.count]
    }

    private static var doneDays: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: daysKey) ?? [])
    }

    static var daysDone: Int { doneDays.count }
    /// When the challenge was last completed, so the "Great job!" card can cheer for it.
    private(set) static var completedAt: Date?

    /// True right after a finished picture completed today's challenge.
    static var justCompleted: Bool {
        guard let completedAt else { return false }
        return Date.now.timeIntervalSince(completedAt) < 5
    }

    static func isDone(on date: Date = .now) -> Bool {
        doneDays.contains(DailyColoringTime.dayKey(for: date))
    }

    /// Checks a finished drawing's fills for today's color (any effect counts) and ticks the day off.
    @discardableResult
    static func check(state: String?, on date: Date = .now) -> Bool {
        guard !isDone(on: date),
              let data = state?.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let fills = json["fills"] as? [String: String] else { return false }
        let target = swatch(on: date).color.hexString
        let used = fills.values.contains { String($0.split(separator: ":").last ?? "").uppercased() == target }
        guard used else { return false }
        var days = doneDays
        days.insert(DailyColoringTime.dayKey(for: date))
        UserDefaults.standard.set(Array(days).sorted(), forKey: daysKey)
        completedAt = .now
        return true
    }
}

/// A small pill in the library: today's color, and a check once a finished picture used it.
struct DailyColorPill: View {
    /// Bumped by the library when drawings change, so the check appears straight away.
    let refresh: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Counts taps, so the swatch bounces and ripples each time its name is said.
    @State private var taps = 0

    var body: some View {
        let swatch = DailyColor.swatch()
        let done = DailyColor.isDone()
        let stillDot = reduceMotion
        HStack(spacing: 8) {
            Circle()
                .fill(swatch.color)
                .frame(width: 22, height: 22)
                .overlay(Circle().stroke(.white, lineWidth: 2))
                .background {
                    if !reduceMotion {
                        // A ring of the color spreading out like a drop in water.
                        Circle()
                            .stroke(swatch.color, lineWidth: 3)
                            .keyframeAnimator(initialValue: Ripple(), trigger: taps) { ring, ripple in
                                ring.scaleEffect(ripple.scale).opacity(ripple.opacity)
                            } keyframes: { _ in
                                KeyframeTrack(\.scale) {
                                    MoveKeyframe(1)
                                    CubicKeyframe(2.4, duration: 0.6)
                                }
                                KeyframeTrack(\.opacity) {
                                    MoveKeyframe(taps == 0 ? 0 : 1)
                                    LinearKeyframe(0, duration: 0.6)
                                }
                            }
                    }
                }
                .keyframeAnimator(initialValue: 1.0, trigger: taps) { dot, scale in
                    dot.scaleEffect(stillDot ? 1 : scale)
                } keyframes: { _ in
                    SpringKeyframe(1.45, duration: 0.15)
                    SpringKeyframe(1.0, duration: 0.35, spring: .bouncy)
                }
            Text("Today's color: \(swatch.name)")
                .font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
            if done {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.paletteYellow)
                    .transition(.scale)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.black.opacity(0.16), in: Capsule())
        .id(refresh)
        .accessibilityElement(children: .combine)
        .accessibilityValue(done ? Text("Done") : Text(""))
        .onTapGesture {
            taps += 1
            ColorSpeaker.shared.say(swatch.name, whenAsked: true)
        }
    }
}

/// One moment of the Today's Color ripple.
private struct Ripple {
    var scale = 1.0
    var opacity = 0.0
}
