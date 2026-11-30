import SwiftUI

/// Mixes colors the way paint does: blue and yellow make green, red and blue make purple.
/// Colors are split into a white part and a paint part; the paint is mixed in red-yellow-blue
/// (the painter's color wheel), then turned back into screen colors.
enum PaintMixer {
    static func mix(_ first: Color, _ second: Color) -> Color {
        let (a, whiteA) = paint(of: first)
        let (b, whiteB) = paint(of: second)
        var mixed = zip(a, b).map { ($0 + $1) / 2 }
        // Averaging two strong paints shouldn't make a weak one: keep the strength they had.
        let strength = ((a.max() ?? 0) + (b.max() ?? 0)) / 2
        if let top = mixed.max(), top > 0 {
            mixed = mixed.map { $0 * strength / top }
        }
        // Different paints mixed together come out a little darker, like on paper.
        let shared = zip(a, b).map { min($0, $1) }.reduce(0, +)
        let total = zip(a, b).map { max($0, $1) }.reduce(0, +)
        let bothPainted = (a.max() ?? 0) > 0 && (b.max() ?? 0) > 0
        let darken = bothPainted && total > 0 ? 1 - 0.15 * (1 - shared / total) : 1
        let white = (whiteA + whiteB) / 2
        let rgb = screenColor(of: mixed).map { min(1, ($0 + white) * darken) }
        return Color(red: rgb[0], green: rgb[1], blue: rgb[2])
    }

    /// Red, yellow and blue paint amounts, and the white underneath.
    private static func paint(of color: Color) -> ([Double], Double) {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        var r = min(max(Double(red), 0), 1), g = min(max(Double(green), 0), 1), b = min(max(Double(blue), 0), 1)
        let white = min(r, g, b)
        r -= white; g -= white; b -= white
        let strongest = max(r, g, b)
        var yellow = min(r, g)
        r -= yellow; g -= yellow
        if b > 0 && g > 0 { b /= 2; g /= 2 }
        yellow += g
        b += g
        let top = max(r, yellow, b)
        if top > 0 {
            let scale = strongest / top
            r *= scale; yellow *= scale; b *= scale
        }
        return ([r, yellow, b], white)
    }

    /// The paint amounts back as red, green and blue light.
    private static func screenColor(of paint: [Double]) -> [Double] {
        var (r, y, b) = (paint[0], paint[1], paint[2])
        let strongest = max(r, y, b)
        var g = min(y, b)
        y -= g; b -= g
        if b > 0 && g > 0 { b *= 2; g *= 2 }
        r += y; g += y
        let top = max(r, g, b)
        if top > 0 {
            let scale = strongest / top
            r *= scale; g *= scale; b *= scale
        }
        return [r, g, b]
    }
}

/// Two paint pots and the color they make. Tapping a paint pours it into the next pot;
/// tapping a pot picks it to fill next. "Paint with it" hands the mix back to the coloring screen.
struct ColorMixerView: View {
    struct Paint: Identifiable {
        let name: String
        let color: Color
        var id: String { name }
    }

    let paints: [Paint]
    let onUse: (Color) -> Void
    let onClose: () -> Void

    @State private var pots: [Color?] = [nil, nil]
    @State private var nextPot = 0
    @State private var stirs = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var result: Color? {
        guard let first = pots[0], let second = pots[1] else { return nil }
        return PaintMixer.mix(first, second)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                HStack {
                    Text("Mix colors")
                        .font(.system(.title, design: .rounded).weight(.heavy))
                        .foregroundStyle(.white)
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
                    .accessibilityLabel("Close")
                }

                GeometryReader { geometry in
                    let scale = min(1, geometry.size.width / 360)
                    HStack(spacing: 14 * scale) {
                        pot(0, size: 76 * scale)
                        symbol("plus", size: 22 * scale)
                        pot(1, size: 76 * scale)
                        symbol("equal", size: 22 * scale)
                        resultBlob(size: 104 * scale)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(height: 104)
                .frame(maxWidth: 520)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 58, maximum: 70), spacing: 14)], spacing: 14) {
                    ForEach(paints) { paint in
                        Button {
                            pour(paint)
                        } label: {
                            Circle()
                                .fill(paint.color)
                                .overlay(Circle().stroke(.white, lineWidth: 3))
                                .shadow(color: .black.opacity(0.16), radius: 3, y: 2)
                                .frame(width: 56, height: 56)
                        }
                        .buttonStyle(SquishButtonStyle())
                        .roundHover()
                        .accessibilityLabel(Text(paint.name))
                    }
                }
                .frame(maxWidth: 520)

                Button {
                    if let result { onUse(result) }
                } label: {
                    Label("Paint with it", systemImage: "paintbrush.pointed.fill")
                        .font(.system(.title3, design: .rounded).weight(.heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 26)
                        .frame(height: 56)
                        .background(result.map { AnyShapeStyle($0) } ?? AnyShapeStyle(Color.white.opacity(0.25)), in: Capsule())
                        .overlay(Capsule().stroke(.white, lineWidth: 3))
                }
                .buttonStyle(.plain)
                .disabled(result == nil)
                .opacity(result == nil ? 0.6 : 1)

            }
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .background(Evening.backdrop.ignoresSafeArea())
    }

    private func pot(_ index: Int, size: CGFloat) -> some View {
        Button {
            nextPot = index
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            ZStack {
                Circle().fill(.white.opacity(0.22))
                if let color = pots[index] {
                    // A new paint pours in from the bottom over the one before.
                    Circle().fill(color).padding(6)
                        .id(color)
                        .transition(.asymmetric(insertion: reduceMotion ? .opacity : .pour, removal: .opacity))
                } else {
                    Image(systemName: "drop")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }
            .overlay(Circle().stroke(.white, lineWidth: nextPot == index ? 5 : 2))
            // The thick ring that marks the next pot glides between them.
            .scaleEffect(nextPot == index && !reduceMotion ? 1.06 : 1)
            .animation(.spring(response: 0.35, dampingFraction: 0.6), value: nextPot)
            .frame(width: size, height: size)
        }
        .buttonStyle(SquishButtonStyle())
        .accessibilityLabel(index == 0 ? Text("First paint") : Text("Second paint"))
        .accessibilityValue(pots[index] == nil ? Text("Empty") : Text("Filled"))
        .accessibilityAddTraits(nextPot == index ? .isSelected : [])
    }

    private func symbol(_ name: String, size: CGFloat) -> some View {
        Image(systemName: name)
            .font(.system(size: size, weight: .heavy))
            .foregroundStyle(.white)
            .accessibilityHidden(true)
    }

    private func resultBlob(size: CGFloat) -> some View {
        ZStack {
            Circle().fill(.white.opacity(0.22))
            if let result {
                Circle()
                    .fill(result)
                    .padding(6)
                    .transition(.scale.combined(with: .opacity))
            } else {
                Image(systemName: "questionmark")
                    .font(.system(size: 30, weight: .heavy))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .overlay(Circle().stroke(.white, lineWidth: 3))
        .frame(width: size, height: size)
        .rotationEffect(.degrees(reduceMotion ? 0 : Double(stirs) * 360))
        .animation(.spring(response: 0.6, dampingFraction: 0.7), value: stirs)
        // A little sparkle each time a new color is stirred up.
        .overlay {
            if result != nil && !reduceMotion {
                SparkleBurst()
                    .frame(width: size * 2.2, height: size * 2.2)
                    .id(stirs)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("New color"))
        .accessibilityValue(result == nil ? Text("Pick two paints") : Text("Ready"))
    }

    private func pour(_ paint: Paint) {
        withAnimation(.easeOut(duration: 0.45)) {
            pots[nextPot] = paint.color
        }
        ColorSpeaker.shared.say(paint.name)
        // The other pot is next, so two taps in a row fill both.
        nextPot = 1 - nextPot
        if result != nil {
            stirs += 1
            SoundEffects.shared.play(.fill)
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

/// A button that squishes down under a finger and springs back, like pressing a soft toy.
struct SquishButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        SquishBody(configuration: configuration)
    }

    private struct SquishBody: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .scaleEffect(configuration.isPressed && isEnabled && !reduceMotion ? 0.86 : 1)
                .animation(.spring(response: 0.25, dampingFraction: 0.5), value: configuration.isPressed)
        }
    }
}

/// Shows a view from the bottom up, the way paint fills a pot.
private struct PourMask: ViewModifier, Animatable {
    var level: Double

    var animatableData: Double {
        get { level }
        set { level = newValue }
    }

    func body(content: Content) -> some View {
        content.mask {
            Rectangle().scale(x: 1, y: level, anchor: .bottom)
        }
    }
}

extension AnyTransition {
    /// Fills a view in from the bottom, like paint poured into a pot.
    static var pour: AnyTransition {
        .modifier(active: PourMask(level: 0), identity: PourMask(level: 1))
    }
}
