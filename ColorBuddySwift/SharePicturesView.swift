import SwiftUI
import UniformTypeIdentifiers

/// A drawing's colored preview as a PNG file, for the share sheet.
struct PicturePNG: Transferable {
    let image: UIImage
    let name: String

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { picture in
            guard let data = picture.image.pngData() else { throw CocoaError(.fileNoSuchFile) }
            return data
        }
        .suggestedFileName { $0.name }
    }
}

/// Every saved drawing with a share button, for grown-ups only: sharing leaves the app,
/// so it lives behind the grown-ups question rather than anywhere reachable without it.
struct SharePicturesView: View {
    let artworkStore: ArtworkStore

    private let columns = [GridItem(.adaptive(minimum: 150, maximum: 210), spacing: 18)]

    var body: some View {
        // Built once per pass: it renders a list entry for every drawing, and the toolbar asks three times.
        let pictures = allPictures
        ScrollView {
            if UIDevice.current.userInterfaceIdiom == .pad {
                Label("Tip: Hold a picture and drag it into Photos, Notes or Messages.", systemImage: "hand.draw")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 18)
                    .padding(.top, 14)
            }

            LazyVGrid(columns: columns, spacing: 18) {
                ForEach(artworkStore.artworks) { artwork in
                    if let preview = artworkStore.preview(for: artwork) {
                        card(artwork, preview: preview)
                    }
                }
            }
            .padding(18)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Share Pictures")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Every drawing in one PDF, with a cover: for printing a booklet or sending to family.
            if !pictures.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    let book = PictureBook(store: artworkStore)
                    ShareLink(item: book, preview: SharePreview(book.title, image: Image(systemName: "book.closed"))) {
                        Label("Picture Book", systemImage: "book.closed")
                    }
                }
            }
            // Every drawing in one go, for sending a batch to family or saving them all to Files.
            if pictures.count > 1 {
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(items: pictures, preview: { picture in
                        SharePreview(picture.name, image: Image(uiImage: picture.image))
                    }) {
                        Label("Share All", systemImage: "square.and.arrow.up.on.square")
                    }
                }
            }
        }
    }

    /// File names are numbered when a page has several drawings ("Cat", "Cat 2"), so saving them
    /// all to one folder never has one file replace another.
    private var allPictures: [PicturePNG] {
        var used: [String: Int] = [:]
        return artworkStore.artworks.compactMap { artwork in
            guard let image = artworkStore.preview(for: artwork) else { return nil }
            let title = artwork.page?.title ?? ""
            let count = (used[title] ?? 0) + 1
            used[title] = count
            return PicturePNG(image: image, name: count == 1 ? title : "\(title) \(count)")
        }
    }

    private func card(_ artwork: Artwork, preview: UIImage) -> some View {
        let title = artwork.page?.title ?? ""
        return ShareLink(
            item: PicturePNG(image: preview, name: title),
            preview: SharePreview(title, image: Image(uiImage: preview))
        ) {
            VStack(spacing: 8) {
                // A fixed-shape card with the picture fitted inside, so wide and tall drawings
                // line up in the grid with their names on one row.
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.white)
                    .aspectRatio(0.82, contentMode: .fit)
                    .overlay {
                        Image(uiImage: preview)
                            .resizable()
                            .scaledToFit()
                            .padding(8)
                    }
                    .shadow(color: .black.opacity(0.12), radius: 4, y: 2)

                Label(title, systemImage: "square.and.arrow.up")
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .hoverEffect(.lift)
        // On iPad a grown-up can drag the picture straight into another app in Split View
        // or Stage Manager. This screen sits behind the grown-ups question, like the share button.
        .draggable(PicturePNG(image: preview, name: title)) {
            Image(uiImage: preview)
                .resizable()
                .scaledToFit()
                .frame(width: 160)
                .padding(6)
                .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .accessibilityLabel(Text("Share \(title)"))
    }
}
