import SwiftUI

// MARK: Certificates

/// A sheet of paper celebrating one sticker, with the artist's name from the grown-ups area when there is one.
struct StickerCertificate: View {
    let sticker: Sticker
    let name: String
    let date: Date

    var body: some View {
        ZStack {
            Color.white
            // A double frame in the sticker's color.
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(sticker.color, lineWidth: 14)
                .padding(24)
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(sticker.color.opacity(0.45), lineWidth: 3)
                .padding(48)

            VStack(spacing: 18) {
                Text("Sticker Award")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color.appLavender)
                    .textCase(.uppercase)
                    .kerning(3)

                ZStack {
                    Circle().fill(.white).shadow(color: .black.opacity(0.18), radius: 6, y: 4)
                    Circle().fill(sticker.color.gradient).padding(10)
                    Image(systemName: sticker.symbolName)
                        .font(.system(size: 92, weight: .bold))
                        .foregroundStyle(.white)
                }
                .frame(width: 190, height: 190)

                Text(sticker.title)
                    .font(.system(size: 52, weight: .heavy, design: .rounded))
                    .foregroundStyle(.black.opacity(0.8))

                if !name.isEmpty {
                    Text("Earned by \(name)")
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .foregroundStyle(.black.opacity(0.65))
                }

                Text(date.formatted(date: .long, time: .omitted))
                    .font(.system(size: 18, weight: .medium, design: .rounded))
                    .foregroundStyle(.black.opacity(0.45))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 90)
        }
    }
}

/// Every earned sticker on one page, each in a dashed circle to cut out, with its name underneath.
struct StickerSheet: View {
    let stickers: [Sticker]
    let name: String

    /// Six across up to thirty-six stickers, then eight across with smaller ones, so every sticker fits one page.
    private var crowded: Bool { stickers.count > 36 }
    private var columnCount: Int { crowded ? 8 : 6 }
    private var cell: CGFloat { crowded ? 62 : 82 }
    private var circleSize: CGFloat { crowded ? 56 : 74 }

    var body: some View {
        VStack(spacing: 22) {
            Text(name.isEmpty ? String(localized: "My Stickers") : String(localized: "\(name)'s Stickers"))
                .font(.system(size: 34, weight: .heavy, design: .rounded))
                .foregroundStyle(Color.appLavender)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(cell), spacing: 8), count: columnCount), spacing: 14) {
                ForEach(stickers) { sticker in
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .strokeBorder(Color.gray.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                            Circle().fill(.white).padding(6)
                            Circle().fill(sticker.color.gradient).padding(12)
                            Image(systemName: sticker.symbolName)
                                .font(.system(size: crowded ? 22 : 28, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        .frame(width: circleSize, height: circleSize)
                        Text(sticker.title)
                            .font(.system(size: crowded ? 10 : 12, weight: .bold, design: .rounded))
                            .foregroundStyle(.black.opacity(0.7))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.top, 44)
        .padding(.horizontal, 30)
        .frame(width: 612, height: 792)
        .background(.white)
    }
}

/// Prints a sticker's certificate on landscape US Letter (the print sheet fits it to A4 and other sizes),
/// or the sheet of every earned sticker on portrait US Letter.
@MainActor
enum CertificatePrinter {
    private static let paper = CGSize(width: 792, height: 612)

    static func printSheet(of stickers: [Sticker]) {
        guard !stickers.isEmpty else { return }
        present(StickerSheet(stickers: stickers, name: PictureSignature.name), size: CGSize(width: 612, height: 792),
                title: String(localized: "Sticker Book"), landscape: false)
    }

    /// Renders a view into a one-page PDF (so text and shapes stay sharp on paper) and opens the print sheet for it.
    private static func present<Content: View>(_ content: Content, size: CGSize, title: String, landscape: Bool) {
        let renderer = ImageRenderer(content: content.frame(width: size.width, height: size.height).environment(\.colorScheme, .light))
        let data = NSMutableData()
        renderer.render { size, draw in
            var box = CGRect(origin: .zero, size: size)
            guard let consumer = CGDataConsumer(data: data as CFMutableData),
                  let context = CGContext(consumer: consumer, mediaBox: &box, nil) else { return }
            context.beginPDFPage(nil)
            draw(context)
            context.endPDFPage()
            context.closePDF()
        }
        guard data.length > 0 else { return }
        let info = UIPrintInfo.printInfo()
        info.jobName = title
        info.outputType = .general
        info.orientation = landscape ? .landscape : .portrait
        let controller = UIPrintInteractionController.shared
        controller.printInfo = info
        controller.printingItem = data as Data
        controller.present(animated: true)
    }

    static func print(_ sticker: Sticker) {
        // The day it was earned, when the book knows it; otherwise the day it's printed.
        let certificate = StickerCertificate(sticker: sticker, name: PictureSignature.name, date: StickerBook.shared.earnedDates[sticker] ?? .now)
        present(certificate, size: paper, title: sticker.title, landscape: true)
    }
}

/// The grown-ups' list of earned stickers, each with a certificate to print.
struct PrintCertificatesView: View {
    @State private var book = StickerBook.shared

    private var earned: [Sticker] {
        Sticker.allCases.filter(book.earned.contains)
    }

    var body: some View {
        List {
            if !earned.isEmpty {
                Section {
                    Button {
                        CertificatePrinter.printSheet(of: earned)
                    } label: {
                        Label("Print a Sticker Sheet", systemImage: "circle.grid.3x3.fill")
                    }
                } footer: {
                    Text("Every sticker your child has earned on one page, ready to cut out.")
                }
            }
            Section {
                ForEach(earned) { sticker in
                    Button {
                        CertificatePrinter.print(sticker)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: sticker.symbolName)
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(sticker.color.gradient, in: Circle())
                            VStack(alignment: .leading, spacing: 2) {
                                Text(sticker.title)
                                    .foregroundStyle(.primary)
                                Text(sticker.hint)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "printer")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityLabel(Text("Print \(sticker.title)"))
                }
            } footer: {
                Text("Prints a certificate for the sticker. It shows your child's name when one is set under Saved pictures.")
            }
        }
        .overlay {
            if earned.isEmpty {
                ContentUnavailableView("No Stickers Yet", systemImage: "star.square.on.square", description: Text("Stickers come from finishing pictures with Done."))
            }
        }
        .navigationTitle("Print a Certificate")
        .navigationBarTitleDisplayMode(.inline)
    }
}
