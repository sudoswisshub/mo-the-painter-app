import UIKit

/// A frame around pictures saved to Photos, picked in the grown-ups area. Drawn before the name
/// and date footer, so the footer sits under the frame like a gallery label.
enum PictureFrame: String, CaseIterable, Identifiable {
    case none
    case rainbow
    case gold
    case starry
    case hearts
    case flowers

    static let key = "ColorBuddySwift.pictureFrame"

    static var current: PictureFrame {
        UserDefaults.standard.string(forKey: key).flatMap(PictureFrame.init(rawValue:)) ?? .none
    }

    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: String(localized: "No Frame")
        case .rainbow: String(localized: "Rainbow")
        case .gold: String(localized: "Gold")
        case .starry: String(localized: "Starry")
        case .hearts: String(localized: "Hearts")
        case .flowers: String(localized: "Flowers")
        }
    }

    /// The picture inside this frame, on a white mat. With no frame it comes back as it was.
    func apply(to image: UIImage) -> UIImage {
        guard self != .none, image.size.width > 0, image.size.height > 0 else { return image }
        let size = image.size
        let border = (min(size.width, size.height) * 0.09).rounded()
        let mat = (border * 0.4).rounded()
        let canvas = CGSize(width: size.width + (border + mat) * 2, height: size.height + (border + mat) * 2)
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = true

        return UIGraphicsImageRenderer(size: canvas, format: format).image { context in
            let full = CGRect(origin: .zero, size: canvas)
            UIColor.white.setFill()
            context.fill(full)
            switch self {
            case .rainbow: drawRainbow(in: full, border: border)
            case .gold: drawGold(in: full, border: border, context: context.cgContext)
            case .starry: drawStarry(in: full, border: border)
            case .hearts: drawHearts(in: full, border: border)
            case .flowers: drawFlowers(in: full, border: border)
            case .none: break
            }
            image.draw(at: CGPoint(x: border + mat, y: border + mat))
        }
    }

    /// Six bands, red outside to purple inside.
    private func drawRainbow(in full: CGRect, border: CGFloat) {
        let colors: [UIColor] = [
            UIColor(red: 0.94, green: 0.24, blue: 0.24, alpha: 1),
            UIColor(red: 1.00, green: 0.54, blue: 0.12, alpha: 1),
            UIColor(red: 1.00, green: 0.82, blue: 0.25, alpha: 1),
            UIColor(red: 0.25, green: 0.75, blue: 0.40, alpha: 1),
            UIColor(red: 0.24, green: 0.48, blue: 0.96, alpha: 1),
            UIColor(red: 0.61, green: 0.22, blue: 0.95, alpha: 1),
        ]
        let band = border / CGFloat(colors.count)
        for (index, color) in colors.enumerated() {
            color.setFill()
            let outer = full.insetBy(dx: band * CGFloat(index), dy: band * CGFloat(index))
            let path = UIBezierPath(rect: outer)
            path.append(UIBezierPath(rect: outer.insetBy(dx: band, dy: band)).reversing())
            path.fill()
        }
    }

    /// A gilded moulding: dark edges around a lighter middle, shaded from top to bottom.
    private func drawGold(in full: CGRect, border: CGFloat, context: CGContext) {
        let ring = UIBezierPath(rect: full)
        ring.append(UIBezierPath(rect: full.insetBy(dx: border, dy: border)).reversing())
        context.saveGState()
        ring.addClip()
        let colors = [
            UIColor(red: 0.98, green: 0.86, blue: 0.48, alpha: 1).cgColor,
            UIColor(red: 0.80, green: 0.60, blue: 0.22, alpha: 1).cgColor,
            UIColor(red: 0.95, green: 0.80, blue: 0.40, alpha: 1).cgColor,
            UIColor(red: 0.66, green: 0.47, blue: 0.16, alpha: 1).cgColor,
        ] as CFArray
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.4, 0.65, 1]) {
            context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: full.minY), end: CGPoint(x: 0, y: full.maxY), options: [])
        }
        context.restoreGState()
        // Two thin dark lines give the moulding its edges.
        UIColor(red: 0.50, green: 0.34, blue: 0.10, alpha: 1).setStroke()
        for inset in [border * 0.18, border * 0.82] {
            let line = UIBezierPath(rect: full.insetBy(dx: inset, dy: inset))
            line.lineWidth = max(1, border * 0.06)
            line.stroke()
        }
    }

    /// A night-sky border with little yellow stars, placed the same way on every picture.
    private func drawStarry(in full: CGRect, border: CGFloat) {
        UIColor(red: 0.16, green: 0.18, blue: 0.42, alpha: 1).setFill()
        let ring = UIBezierPath(rect: full)
        ring.append(UIBezierPath(rect: full.insetBy(dx: border, dy: border)).reversing())
        ring.fill()

        UIColor(red: 1.00, green: 0.84, blue: 0.30, alpha: 1).setFill()
        for (center, size) in decorations(in: full, border: border) {
            Self.star(at: center, radius: border * (0.22 + size * 0.12)).fill()
        }
    }

    /// A pink border with little white hearts, placed the same way as the stars.
    private func drawHearts(in full: CGRect, border: CGFloat) {
        UIColor(red: 0.96, green: 0.45, blue: 0.68, alpha: 1).setFill()
        let ring = UIBezierPath(rect: full)
        ring.append(UIBezierPath(rect: full.insetBy(dx: border, dy: border)).reversing())
        ring.fill()

        UIColor.white.setFill()
        for (center, size) in decorations(in: full, border: border) {
            Self.heart(at: center, radius: border * (0.2 + size * 0.1)).fill()
        }
    }

    /// A grass-green border with little white flowers, each with a yellow middle, placed the same way as the stars.
    private func drawFlowers(in full: CGRect, border: CGFloat) {
        UIColor(red: 0.30, green: 0.70, blue: 0.38, alpha: 1).setFill()
        let ring = UIBezierPath(rect: full)
        ring.append(UIBezierPath(rect: full.insetBy(dx: border, dy: border)).reversing())
        ring.fill()

        for (center, size) in decorations(in: full, border: border) {
            let radius = border * (0.26 + size * 0.1)
            let petal = radius * 0.4
            UIColor.white.setFill()
            for index in 0..<5 {
                let angle = -CGFloat.pi / 2 + CGFloat(index) * .pi * 2 / 5
                let at = CGPoint(x: center.x + radius * 0.6 * cos(angle), y: center.y + radius * 0.6 * sin(angle))
                UIBezierPath(ovalIn: CGRect(x: at.x - petal, y: at.y - petal, width: petal * 2, height: petal * 2)).fill()
            }
            UIColor(red: 1.00, green: 0.82, blue: 0.25, alpha: 1).setFill()
            let middle = radius * 0.28
            UIBezierPath(ovalIn: CGRect(x: center.x - middle, y: center.y - middle, width: middle * 2, height: middle * 2)).fill()
        }
    }

    /// Where the little shapes go: along each side, in the middle of the border, a little jittered,
    /// the same on every picture. Each comes with a size between 0 and 1.
    private func decorations(in full: CGRect, border: CGFloat) -> [(CGPoint, CGFloat)] {
        let spacing = border * 1.6
        var seed: UInt64 = 42
        func random() -> CGFloat {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return CGFloat(seed >> 33) / CGFloat(UInt64(1) << 31)
        }
        // Stars along each side, in the middle of the border, a little jittered.
        var centers: [CGPoint] = []
        var x = full.minX + border / 2
        while x < full.maxX {
            centers.append(CGPoint(x: x, y: full.minY + border / 2))
            centers.append(CGPoint(x: x, y: full.maxY - border / 2))
            x += spacing
        }
        var y = full.minY + border / 2 + spacing
        while y < full.maxY - spacing / 2 {
            centers.append(CGPoint(x: full.minX + border / 2, y: y))
            centers.append(CGPoint(x: full.maxX - border / 2, y: y))
            y += spacing
        }
        return centers.map { center in
            let jittered = CGPoint(x: center.x + (random() - 0.5) * border * 0.3, y: center.y + (random() - 0.5) * border * 0.3)
            return (jittered, random())
        }
    }

    /// The heart the drawing page uses for its stamp, around a unit circle.
    private static func heart(at center: CGPoint, radius: CGFloat) -> UIBezierPath {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: center.x + x * radius, y: center.y + y * radius)
        }
        let path = UIBezierPath()
        path.move(to: point(0, 0.9))
        path.addCurve(to: point(-1, -0.3), controlPoint1: point(-0.35, 0.62), controlPoint2: point(-1, 0.18))
        path.addCurve(to: point(-0.38, -0.95), controlPoint1: point(-1, -0.72), controlPoint2: point(-0.68, -0.95))
        path.addCurve(to: point(0, -0.7), controlPoint1: point(-0.18, -0.95), controlPoint2: point(-0.05, -0.84))
        path.addCurve(to: point(0.38, -0.95), controlPoint1: point(0.05, -0.84), controlPoint2: point(0.18, -0.95))
        path.addCurve(to: point(1, -0.3), controlPoint1: point(0.68, -0.95), controlPoint2: point(1, -0.72))
        path.addCurve(to: point(0, 0.9), controlPoint1: point(1, 0.18), controlPoint2: point(0.35, 0.62))
        path.close()
        return path
    }

    private static func star(at center: CGPoint, radius: CGFloat) -> UIBezierPath {
        let path = UIBezierPath()
        for index in 0..<10 {
            let r = index.isMultiple(of: 2) ? radius : radius * 0.45
            let angle = -CGFloat.pi / 2 + CGFloat(index) * .pi / 5
            let point = CGPoint(x: center.x + r * cos(angle), y: center.y + r * sin(angle))
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.close()
        return path
    }
}
