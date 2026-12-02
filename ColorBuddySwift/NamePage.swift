import CoreText
import UIKit

/// "My Name": a coloring page made on the device from the artist's name in the grown-ups area,
/// in big rounded letters, one part per letter, with a few stars around them.
/// Letters come from the system font, so names in any script work.
enum NamePage {
    static let width: CGFloat = 800
    static let height: CGFloat = 600

    static func svg(for name: String) -> String {
        let text = name.isEmpty ? String(localized: "Hello!") : name
        let letters = letterPaths(for: text)
        var body = [
            "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"0 0 \(Int(width)) \(Int(height))\">",
            "<rect x=\"0\" y=\"0\" width=\"\(Int(width))\" height=\"\(Int(height))\" fill=\"#ffffff\"/>",
            "<path data-region=\"bg\" fill=\"#ffffff\" stroke=\"none\" d=\"M0 0H\(Int(width))V\(Int(height))H0Z\"/>",
        ]
        let stars = starPaths()
        for (index, star) in stars.enumerated() {
            body.append("<path data-region=\"star\(index + 1)\" fill=\"#ffffff\" stroke=\"none\" d=\"\(star)\"/>")
        }
        for (index, letter) in letters.enumerated() {
            // Nonzero filling: font outlines wind the hole in an "a" or "o" the other way, so it stays the
            // background, while strokes that cross (as in some Japanese and Chinese letters) stay filled.
            body.append("<path data-region=\"letter\(index + 1)\" fill=\"#ffffff\" stroke=\"none\" d=\"\(letter)\"/>")
        }
        body.append("<g fill=\"none\" stroke=\"#111111\" stroke-width=\"7\" stroke-linejoin=\"round\" stroke-linecap=\"round\">")
        body += (stars + letters).map { "<path d=\"\($0)\"/>" }
        body.append("</g>")
        body.append("</svg>")
        return body.joined(separator: "\n")
    }

    /// The name in lines of a few words each, every letter as its own SVG path, scaled and centered
    /// to fill most of the page.
    private static func letterPaths(for text: String) -> [String] {
        let base = UIFont.systemFont(ofSize: 200, weight: .black)
        let font = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 200) } ?? base

        // Greedy lines of up to about ten characters; at most three lines.
        var lines: [String] = []
        for word in text.split(separator: " ").map(String.init) {
            if let last = lines.last, last.count + 1 + word.count <= 10 {
                lines[lines.count - 1] = last + " " + word
            } else {
                lines.append(word)
            }
        }
        if lines.count > 3 {
            lines = Array(lines.prefix(2)) + [lines.dropFirst(2).joined(separator: " ")]
        }

        // Each line's glyph outlines, in font units (y up), with its width.
        struct Line { var glyphs: [CGPath]; var width: CGFloat }
        let lineHeight = font.ascender - font.descender
        var laidOut: [Line] = []
        for line in lines {
            let attributed = NSAttributedString(string: line, attributes: [.font: font])
            let ctLine = CTLineCreateWithAttributedString(attributed)
            var glyphs: [CGPath] = []
            for run in (CTLineGetGlyphRuns(ctLine) as? [CTRun]) ?? [] {
                let count = CTRunGetGlyphCount(run)
                guard count > 0 else { continue }
                let attributes = CTRunGetAttributes(run) as NSDictionary
                // The run's own font, which may be a fallback for letters the system font lacks.
                let runFont: CTFont
                if let value = attributes[kCTFontAttributeName as String], CFGetTypeID(value as CFTypeRef) == CTFontGetTypeID() {
                    runFont = value as! CTFont
                } else {
                    runFont = font as CTFont
                }
                var ids = [CGGlyph](repeating: 0, count: count)
                var positions = [CGPoint](repeating: .zero, count: count)
                CTRunGetGlyphs(run, CFRange(location: 0, length: count), &ids)
                CTRunGetPositions(run, CFRange(location: 0, length: count), &positions)
                for (glyph, position) in zip(ids, positions) {
                    var move = CGAffineTransform(translationX: position.x, y: position.y)
                    if let path = CTFontCreatePathForGlyph(runFont, glyph, &move), !path.boundingBoxOfPath.isEmpty {
                        glyphs.append(path)
                    }
                }
            }
            laidOut.append(Line(glyphs: glyphs, width: CGFloat(CTLineGetTypographicBounds(ctLine, nil, nil, nil))))
        }

        let blockWidth = laidOut.map(\.width).max() ?? 1
        let blockHeight = lineHeight * CGFloat(laidOut.count)
        let scale = min((width - 120) / max(blockWidth, 1), (height - 170) / max(blockHeight, 1))
        let top = (height - blockHeight * scale) / 2

        var paths: [String] = []
        for (row, line) in laidOut.enumerated() {
            let left = (width - line.width * scale) / 2
            let baseline = top + (CGFloat(row) * lineHeight + font.ascender) * scale
            // Font units are y-up; the page is y-down.
            let transform = CGAffineTransform(a: scale, b: 0, c: 0, d: -scale, tx: left, ty: baseline)
            for glyph in line.glyphs {
                if let placed = glyph.copy(using: [transform]) {
                    paths.append(svgPath(placed))
                }
            }
        }
        return paths
    }

    /// Five stars in the corners and along the edges, always in the same places.
    private static func starPaths() -> [String] {
        let spots: [(CGFloat, CGFloat, CGFloat)] = [(70, 70, 34), (730, 75, 30), (60, 530, 28), (740, 525, 34), (400, 45, 22)]
        return spots.map { x, y, r in
            let path = CGMutablePath()
            for index in 0..<10 {
                let radius = index.isMultiple(of: 2) ? r : r * 0.45
                let angle = -CGFloat.pi / 2 + CGFloat(index) * .pi / 5
                let point = CGPoint(x: x + radius * cos(angle), y: y + radius * sin(angle))
                if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.closeSubpath()
            return svgPath(path)
        }
    }

    private static func svgPath(_ path: CGPath) -> String {
        var d = ""
        func f(_ value: CGFloat) -> String { String(format: "%.1f", value) }
        path.applyWithBlock { element in
            let points = element.pointee.points
            switch element.pointee.type {
            case .moveToPoint: d += "M\(f(points[0].x)) \(f(points[0].y))"
            case .addLineToPoint: d += "L\(f(points[0].x)) \(f(points[0].y))"
            case .addQuadCurveToPoint: d += "Q\(f(points[0].x)) \(f(points[0].y)) \(f(points[1].x)) \(f(points[1].y))"
            case .addCurveToPoint: d += "C\(f(points[0].x)) \(f(points[0].y)) \(f(points[1].x)) \(f(points[1].y)) \(f(points[2].x)) \(f(points[2].y))"
            case .closeSubpath: d += "Z"
            @unknown default: break
            }
        }
        return d
    }
}

extension ColoringPage {
    /// The page's SVG: from the app bundle, or made on the device for My Name.
    func svgSource() -> String? {
        if self == .myName {
            return NamePage.svg(for: PictureSignature.name)
        }
        // Each scanned drawing has its own page; the canvas reads it from the drawing's state.
        if self == .scanned { return nil }
        guard let url = Bundle.main.url(forResource: rawValue, withExtension: "svg") else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    /// What thumbnails are cached under: My Name changes with the name, so the name is part of it.
    var thumbnailKey: String {
        guard self == .myName else { return rawValue }
        // FNV-1a, stable across launches (Swift's own hashing isn't).
        var hash: UInt64 = 0xcbf29ce484222325
        for byte in PictureSignature.name.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        return "myName-\(String(hash, radix: 16))"
    }
}
