import SwiftUI
import UIKit

/// Lays the palette out as the largest swatches (up to maxCell points: 72, or 88 on the largest iPads) that fit the room left.
struct PaletteGrid {
    let columns: Int
    let cell: CGFloat

    var spacing: CGFloat { (cell * 0.3).rounded() }
    var padding: CGFloat { (cell * 0.39).rounded() }

    /// extraRows reserves room for rows above the colors, like the effects row.
    init(count: Int, extraRows: Int = 0, available: CGSize, maxCell: CGFloat = 72) {
        var best = (columns: 5, cell: CGFloat(0))
        for columns in [5, 4, 7, 10] {
            let rows = (count + columns - 1) / columns + extraRows
            // Each cell plus its share of the 0.3 spacing, plus 0.39 padding on both sides.
            let byWidth = available.width / (CGFloat(columns) * 1.3 - 0.3 + 0.78)
            let byHeight = available.height / (CGFloat(rows) * 1.3 - 0.3 + 0.78)
            let cell = min(maxCell, byWidth, byHeight)
            if cell > best.cell + 0.5 {
                best = (columns, cell)
            }
        }
        columns = best.columns
        cell = max(28, best.cell.rounded(.down))
    }
}

struct PaletteColor {
    let name: String
    let color: Color

    init(_ name: String.LocalizationValue, _ color: Color) {
        self.name = String(localized: name)
        self.color = color
    }
}

/// A round swatch showing a color with a paint effect, drawn to look like the paint on the page.
struct PaintSwatch: View {
    let color: Color
    let effect: PaintEffect

    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            let circle = Path(ellipseIn: rect)
            context.clip(to: circle)

            if effect == .rainbow {
                context.fill(circle, with: .linearGradient(
                    Gradient(colors: PaintEffect.rainbowColors),
                    startPoint: .zero,
                    endPoint: CGPoint(x: size.width, y: size.height)
                ))
                return
            }

            if effect == .fade {
                // The same top-to-bottom softening the page draws, to 70% toward white.
                let pale = Color(UIColor(color).mixed(withWhite: 0.7))
                context.fill(circle, with: .linearGradient(
                    Gradient(colors: [color, pale]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: 0, y: size.height)
                ))
                return
            }

            context.fill(circle, with: .color(color))
            let tile = size.width / 3.5
            let white = GraphicsContext.Shading.color(.white.opacity(0.9))

            switch effect {
            case .dots:
                for row in stride(from: 0.0, to: size.height + tile, by: tile) {
                    for column in stride(from: 0.0, to: size.width + tile, by: tile) {
                        for offset in [0.25, 0.75] {
                            let center = CGPoint(x: column + tile * offset, y: row + tile * offset)
                            let radius = tile * 0.15
                            context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)), with: white)
                        }
                    }
                }
            case .stripes:
                var stripes = context
                stripes.translateBy(x: size.width / 2, y: size.height / 2)
                stripes.rotate(by: .degrees(45))
                let span = max(size.width, size.height) * 1.5
                for x in stride(from: -span, to: span, by: tile) {
                    stripes.fill(Path(CGRect(x: x, y: -span, width: tile * 0.35, height: span * 2)), with: white)
                }
            case .checks:
                let step = tile * 1.2
                let square = step / 2
                for row in stride(from: 0.0, to: size.height + step, by: step) {
                    for column in stride(from: 0.0, to: size.width + step, by: step) {
                        context.fill(Path(CGRect(x: column, y: row, width: square, height: square)), with: white)
                        context.fill(Path(CGRect(x: column + square, y: row + square, width: square, height: square)), with: white)
                    }
                }
            case .zigzag:
                let step = tile * 1.2
                for row in stride(from: 0.0, to: size.height + step, by: step) {
                    var band = Path()
                    band.move(to: CGPoint(x: 0, y: row + step * 0.5))
                    var x = 0.0
                    var up = true
                    while x <= size.width + step {
                        x += step / 4
                        band.addLine(to: CGPoint(x: x, y: row + step * (up ? 0.22 : 0.5)))
                        up.toggle()
                    }
                    band.addLine(to: CGPoint(x: x, y: row + step * 0.78))
                    up = false
                    while x > 0 {
                        x -= step / 4
                        band.addLine(to: CGPoint(x: x, y: row + step * (up ? 0.5 : 0.78)))
                        up.toggle()
                    }
                    band.closeSubpath()
                    context.fill(band, with: white)
                }
            case .diamonds:
                let step = tile * 1.2
                for row in stride(from: 0.0, to: size.height + step, by: step) {
                    for column in stride(from: 0.0, to: size.width + step, by: step) {
                        var diamond = Path()
                        diamond.move(to: CGPoint(x: column + step * 0.5, y: row + step * 0.08))
                        diamond.addLine(to: CGPoint(x: column + step * 0.92, y: row + step * 0.5))
                        diamond.addLine(to: CGPoint(x: column + step * 0.5, y: row + step * 0.92))
                        diamond.addLine(to: CGPoint(x: column + step * 0.08, y: row + step * 0.5))
                        diamond.closeSubpath()
                        context.fill(diamond, with: white)
                    }
                }
            case .confetti:
                // The same bits of paper as the page's pattern: dots and little bars in other colors.
                let pieces: [(CGFloat, CGFloat, CGFloat, CGFloat, Color)] = [
                    (0.22, 0.22, 0.06, 0.06, .pink), (0.58, 0.13, 0.14, 0.06, .yellow), (0.84, 0.30, 0.05, 0.05, .blue),
                    (0.13, 0.65, 0.06, 0.14, .green), (0.46, 0.52, 0.05, 0.05, .white), (0.75, 0.75, 0.14, 0.06, .pink),
                    (0.30, 0.86, 0.05, 0.05, .yellow)
                ]
                for (x, y, w, h, color) in pieces {
                    let rect = CGRect(x: x * size.width - w * size.width / 2, y: y * size.height - h * size.height / 2, width: w * size.width, height: h * size.height)
                    context.fill(w == h ? Path(ellipseIn: rect) : Path(rect), with: .color(color))
                }
            case .flowers:
                let step = tile * 1.4
                for row in stride(from: 0.0, to: size.height + step, by: step) {
                    for column in stride(from: 0.0, to: size.width + step, by: step) {
                        let center = CGPoint(x: column + step / 2, y: row + step / 2)
                        let petal = step * 0.11
                        var flower = Path()
                        for index in 0..<5 {
                            let angle = -Double.pi / 2 + Double(index) * Double.pi * 2 / 5
                            let at = CGPoint(x: center.x + step * 0.2 * cos(angle), y: center.y + step * 0.2 * sin(angle))
                            flower.addEllipse(in: CGRect(x: at.x - petal, y: at.y - petal, width: petal * 2, height: petal * 2))
                        }
                        context.fill(flower, with: white)
                    }
                }
            case .moons:
                let step = tile * 1.3
                for row in stride(from: 0.0, to: size.height + step, by: step) {
                    for column in stride(from: 0.0, to: size.width + step, by: step) {
                        let radius = step * 0.34
                        let center = CGPoint(x: column + step / 2, y: row + step / 2)
                        let bite = CGPoint(x: center.x + radius * 0.4, y: center.y - radius * 0.4)
                        let moon = Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
                            .subtracting(Path(ellipseIn: CGRect(x: bite.x - radius * 0.8, y: bite.y - radius * 0.8, width: radius * 1.6, height: radius * 1.6)))
                        context.fill(moon, with: white)
                    }
                }
            case .waves:
                let step = tile * 1.2
                for row in stride(from: 0.0, to: size.height + step, by: step) {
                    for column in stride(from: 0.0, to: size.width + step, by: step) {
                        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: column + step * x, y: row + step * y) }
                        var wave = Path()
                        wave.move(to: point(0, 0.5))
                        wave.addCurve(to: point(0.5, 0.5), control1: point(0.125, 0.2), control2: point(0.375, 0.2))
                        wave.addCurve(to: point(1, 0.5), control1: point(0.625, 0.8), control2: point(0.875, 0.8))
                        wave.addLine(to: point(1, 0.72))
                        wave.addCurve(to: point(0.5, 0.72), control1: point(0.875, 1.02), control2: point(0.625, 1.02))
                        wave.addCurve(to: point(0, 0.72), control1: point(0.375, 0.42), control2: point(0.125, 0.42))
                        wave.closeSubpath()
                        context.fill(wave, with: white)
                    }
                }
            case .stars:
                let step = tile * 1.4
                for row in stride(from: 0.0, to: size.height + step, by: step) {
                    for column in stride(from: 0.0, to: size.width + step, by: step) {
                        context.fill(Self.star(center: CGPoint(x: column + step / 2, y: row + step / 2), radius: step * 0.32), with: white)
                    }
                }
            case .hearts:
                let step = tile * 1.3
                for row in stride(from: 0.0, to: size.height + step, by: step) {
                    for column in stride(from: 0.0, to: size.width + step, by: step) {
                        for offset in [0.27, 0.75] {
                            context.fill(Self.heart(center: CGPoint(x: column + step * offset, y: row + step * offset), radius: step * 0.16), with: white)
                        }
                    }
                }
            case .glitter:
                // Fixed specks, so the swatch doesn't twinkle differently on every redraw.
                let specks: [(CGFloat, CGFloat, CGFloat)] = [
                    (0.22, 0.30, 0.05), (0.62, 0.18, 0.04), (0.78, 0.55, 0.05), (0.35, 0.70, 0.04),
                    (0.55, 0.45, 0.03), (0.18, 0.55, 0.03), (0.70, 0.82, 0.04), (0.45, 0.25, 0.03)
                ]
                for (x, y, r) in specks {
                    let radius = r * size.width
                    context.fill(Path(ellipseIn: CGRect(x: x * size.width - radius, y: y * size.height - radius, width: radius * 2, height: radius * 2)), with: white)
                }
                context.fill(Self.star(center: CGPoint(x: size.width * 0.42, y: size.height * 0.5), radius: size.width * 0.16, points: 4, innerRatio: 0.25), with: .color(.white))
            case .plain, .rainbow, .fade:
                break
            }
        }
        .clipShape(Circle())
    }

    /// The same heart the drawing page uses for its stamp and pattern, around a unit circle.
    static func heart(center: CGPoint, radius: CGFloat) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: center.x + x * radius, y: center.y + y * radius)
        }
        var path = Path()
        path.move(to: point(0, 0.9))
        path.addCurve(to: point(-1, -0.3), control1: point(-0.35, 0.62), control2: point(-1, 0.18))
        path.addCurve(to: point(-0.38, -0.95), control1: point(-1, -0.72), control2: point(-0.68, -0.95))
        path.addCurve(to: point(0, -0.7), control1: point(-0.18, -0.95), control2: point(-0.05, -0.84))
        path.addCurve(to: point(0.38, -0.95), control1: point(0.05, -0.84), control2: point(0.18, -0.95))
        path.addCurve(to: point(1, -0.3), control1: point(0.68, -0.95), control2: point(1, -0.72))
        path.addCurve(to: point(0, 0.9), control1: point(1, 0.18), control2: point(0.35, 0.62))
        path.closeSubpath()
        return path
    }

    static func star(center: CGPoint, radius: CGFloat, points: Int = 5, innerRatio: CGFloat = 0.45) -> Path {
        var path = Path()
        for index in 0..<(points * 2) {
            let length = index.isMultiple(of: 2) ? radius : radius * innerRatio
            let angle = -Double.pi / 2 + Double(index) * Double.pi / Double(points)
            let point = CGPoint(x: center.x + length * cos(angle), y: center.y + length * sin(angle))
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}

extension UIColor {
    /// This color moved the given fraction of the way to white, like the drawing page's shade().
    func mixed(withWhite amount: CGFloat) -> UIColor {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return UIColor(red: red + (1 - red) * amount, green: green + (1 - green) * amount, blue: blue + (1 - blue) * amount, alpha: alpha)
    }

    /// This color moved the given fraction of the way to black.
    func mixed(withBlack amount: CGFloat) -> UIColor {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return UIColor(red: red * (1 - amount), green: green * (1 - amount), blue: blue * (1 - amount), alpha: alpha)
    }
}

/// The coloring screen's actions for the Coloring menu, published by the window that is in front.
/// The grown-ups' switch for the magic colors button.
enum MagicColors {
    static let enabledKey = "ColorBuddySwift.magicColors"
    /// The palette's Color by number switch, remembered between pictures.
    static let colorByNumberKey = "ColorBuddySwift.colorByNumber"
}
