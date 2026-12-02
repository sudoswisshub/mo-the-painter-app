import SwiftUI
import UniformTypeIdentifiers

/// Every drawing in one PDF, oldest first like a scrapbook: a cover, then one picture per page with
/// its name and the day it was last colored. For grown-ups to print, or to send to family.
struct PictureBook: Transferable {
    struct Entry {
        let image: UIImage
        let title: String
        let date: Date
    }

    let entries: [Entry]
    /// The artist's name from the grown-ups area; empty when none was given.
    let artist: String

    var title: String {
        artist.isEmpty ? String(localized: "My Picture Book") : String(localized: "\(artist)'s Picture Book")
    }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .pdf) { book in
            book.makePDF()
        }
        .suggestedFileName { $0.title }
    }

    /// US Letter in points; printing fits it to A4 and other sizes.
    private static let paper = CGRect(x: 0, y: 0, width: 612, height: 792)
    private static let margin: CGFloat = 54

    func makePDF() -> Data {
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [kCGPDFContextTitle as String: title, kCGPDFContextCreator as String: "Mo the Painter"]
        let renderer = UIGraphicsPDFRenderer(bounds: Self.paper, format: format)
        return renderer.pdfData { context in
            context.beginPage()
            drawCover()
            for entry in entries {
                context.beginPage()
                draw(entry)
            }
        }
    }

    private func drawCover() {
        let paper = Self.paper
        // A soft lavender band and a white card, matching the app's colors.
        UIColor(Color.appLavender).setFill()
        UIBezierPath(rect: paper).fill()
        let card = paper.insetBy(dx: 40, dy: 40)
        UIColor.white.setFill()
        UIBezierPath(roundedRect: card, cornerRadius: 28).fill()

        // A peek at the newest drawing in the middle of the cover.
        var y = card.minY + 90
        y += Self.drawText(title, font: Self.font(40, .heavy), color: UIColor(Color.appLavender), in: card.insetBy(dx: 30, dy: 0), y: y)
        if let newest = entries.last {
            let frame = Self.fit(newest.image.size, in: CGRect(x: card.minX + 60, y: y + 30, width: card.width - 120, height: card.height - (y - card.minY) - 190))
            newest.image.draw(in: frame)
            y = frame.maxY
        }
        let count = String(localized: "\(entries.count) pictures")
        y += 34
        y += Self.drawText(count, font: Self.font(22, .semibold), color: UIColor(white: 0.35, alpha: 1), in: card, y: y)
        if let first = entries.first?.date, let last = entries.last?.date {
            let range = Calendar.current.isDate(first, inSameDayAs: last)
                ? first.formatted(date: .long, time: .omitted)
                : "\(first.formatted(date: .abbreviated, time: .omitted)) – \(last.formatted(date: .abbreviated, time: .omitted))"
            _ = Self.drawText(range, font: Self.font(16, .medium), color: UIColor(white: 0.5, alpha: 1), in: card, y: y + 6)
        }
    }

    private func draw(_ entry: Entry) {
        let paper = Self.paper
        let captionHeight: CGFloat = 90
        let area = CGRect(x: Self.margin, y: Self.margin, width: paper.width - Self.margin * 2,
                          height: paper.height - Self.margin * 2 - captionHeight)
        let frame = Self.fit(entry.image.size, in: area)
        entry.image.draw(in: frame)
        UIColor(white: 0.85, alpha: 1).setStroke()
        let border = UIBezierPath(roundedRect: frame.insetBy(dx: -8, dy: -8), cornerRadius: 12)
        border.lineWidth = 1.5
        border.stroke()

        var y = frame.maxY + 30
        if !entry.title.isEmpty {
            y += Self.drawText(entry.title, font: Self.font(26, .heavy), color: UIColor(white: 0.2, alpha: 1), in: paper, y: y)
        }
        _ = Self.drawText(entry.date.formatted(date: .long, time: .omitted), font: Self.font(15, .medium),
                          color: UIColor(white: 0.5, alpha: 1), in: paper, y: y + 4)
    }

    /// The largest rectangle with the image's shape that fits in `area`, centered.
    private static func fit(_ size: CGSize, in area: CGRect) -> CGRect {
        guard size.width > 0, size.height > 0, area.width > 0, area.height > 0 else { return .zero }
        let scale = min(area.width / size.width, area.height / size.height)
        let fitted = CGSize(width: size.width * scale, height: size.height * scale)
        return CGRect(x: area.midX - fitted.width / 2, y: area.midY - fitted.height / 2, width: fitted.width, height: fitted.height)
    }

    private static func font(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        return base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) } ?? base
    }

    /// Draws one centered line across `rect` at `y` and returns its height.
    private static func drawText(_ text: String, font: UIFont, color: UIColor, in rect: CGRect, y: CGFloat) -> CGFloat {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineBreakMode = .byTruncatingTail
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .paragraphStyle: paragraph]
        let height = ceil(font.lineHeight)
        (text as NSString).draw(in: CGRect(x: rect.minX + 20, y: y, width: rect.width - 40, height: height), withAttributes: attributes)
        return height
    }
}

extension PictureBook {
    /// The book for every drawing with a preview, oldest first.
    @MainActor
    init(store: ArtworkStore) {
        entries = store.artworks.reversed().compactMap { artwork in
            guard let image = store.preview(for: artwork) else { return nil }
            let title = artwork.page.flatMap { $0 == .blank ? nil : $0.title } ?? ""
            return Entry(image: image, title: title, date: artwork.updated)
        }
        artist = PictureSignature.name
    }
}
