import SwiftUI
import UniformTypeIdentifiers
import SimpleToast

/// The backup file for the share sheet. It's made when shared, not when the grown-ups area opens.
struct DrawingsBackup: Transferable {
    let store: ArtworkStore

    static var fileName: String { String(localized: "Mo the Painter Backup") }

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { backup in
            let data = await MainActor.run {
                backup.store.makeBackup(stickers: StickerBook.shared.backupRecord)
            }
            guard let data else { throw CocoaError(.fileWriteUnknown) }
            return data
        }
        .suggestedFileName { _ in DrawingsBackup.fileName }
    }
}

/// Drawings deleted in the last 30 days, each with a button to bring it back.
struct RecentlyDeletedView: View {
    let artworkStore: ArtworkStore
    @State private var confirmingErase = false
    @State private var showRestoredToast = false

    private let columns = [GridItem(.adaptive(minimum: 140, maximum: 200), spacing: 18)]

    private func daysLeft(_ entry: ArtworkStore.TrashedArtwork) -> Int {
        let elapsed = Calendar.current.dateComponents([.day], from: entry.deleted, to: .now).day ?? 0
        return max(1, ArtworkStore.trashDays - elapsed)
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 18) {
                ForEach(artworkStore.trashed) { entry in
                    VStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(.white)
                            .aspectRatio(0.82, contentMode: .fit)
                            .overlay {
                                if let preview = artworkStore.trashPreview(for: entry) {
                                    Image(uiImage: preview).resizable().scaledToFit().padding(8)
                                } else if let page = entry.artwork.page {
                                    SVGThumbnailView(page: page).padding(8)
                                }
                            }
                            .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
                        Text(entry.artwork.page?.title ?? "")
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Text("\(daysLeft(entry)) days left")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Button {
                            withAnimation { artworkStore.restoreFromTrash(entry.id) }
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                            showRestoredToast = true
                        } label: {
                            Label("Bring Back", systemImage: "arrow.uturn.backward")
                                .font(.subheadline.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
            .padding(18)
        }
        .overlay {
            if artworkStore.trashed.isEmpty {
                ContentUnavailableView("Nothing Deleted", systemImage: "trash", description: Text("Deleted drawings stay here for 30 days."))
            }
        }
        .background(Color(.systemGroupedBackground))
        .simpleToast(isPresented: $showRestoredToast, options: SimpleToastOptions(alignment: .bottom, hideAfter: 2, animation: .spring(duration: 0.35), modifierType: .slide)) {
            Label("Picture is back!", systemImage: "arrow.uturn.backward.circle.fill")
                .font(.system(.headline, design: .rounded).weight(.heavy))
                .foregroundStyle(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.appLavender, in: Capsule())
                .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
                .padding(.bottom, 24)
        }
        .navigationTitle("Recently Deleted")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !artworkStore.trashed.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button("Delete All Now", role: .destructive) { confirmingErase = true }
                }
            }
        }
        .alert("Delete these drawings for good?", isPresented: $confirmingErase) {
            Button("Delete", role: .destructive) {
                withAnimation { artworkStore.eraseFromTrash(nil) }
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("They can't be brought back after this.")
        }
    }
}
