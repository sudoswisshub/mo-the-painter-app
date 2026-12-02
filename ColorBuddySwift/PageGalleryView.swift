import SwiftUI

/// Every drawing of one page, newest first, with a card to start a fresh one.
/// Shown when a page that already has drawings is picked in the library.
struct PageGalleryView: View {
    let page: ColoringPage
    let artworkStore: ArtworkStore
    let onNew: () -> Void
    let onOpen: (Artwork) -> Void
    let onClose: () -> Void

    @State private var pendingDelete: Artwork?
    @State private var showingArtShow = false
    @State private var puzzle: PuzzlePicture?
    /// The drawing an artist is recording a few words about.
    @State private var voiceNote: PuzzlePicture?
    @State private var voiceNotes = VoiceNotes.shared
    @AppStorage(VoiceNotes.enabledKey) private var talkingPictures = false
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Turns true just after the gallery opens, so the cards deal in one after another.
    @State private var dealt = false

    /// The library's tile size (set by pinching there or here), so both screens match.
    @AppStorage("ColorBuddySwift.libraryTileScale") private var tileScale = 1.0
    @State private var pinchScale: CGFloat = 1

    private var isRoomy: Bool {
        horizontalSizeClass == .regular && verticalSizeClass == .regular
    }

    private var liveTileScale: Double {
        min(max(tileScale * Double(pinchScale), 0.75), 1.6)
    }

    /// On iPad the sheet is page-sized, so the cards grow to match the library's tiles.
    private var columns: [GridItem] {
        let scale = isRoomy ? liveTileScale : 1
        return isRoomy
            ? [GridItem(.adaptive(minimum: 190 * scale, maximum: 250 * scale), spacing: 30)]
            : [GridItem(.adaptive(minimum: 130, maximum: 180), spacing: 22)]
    }

    private var tilePinch: some Gesture {
        MagnifyGesture()
            .onChanged { value in pinchScale = value.magnification }
            .onEnded { value in
                let settled = min(max(tileScale * Double(value.magnification), 0.75), 1.6)
                withAnimation(.spring(duration: 0.3)) {
                    tileScale = settled
                    pinchScale = 1
                }
            }
    }

    var body: some View {
        let artworks = artworkStore.artworks(for: page)

        VStack(spacing: 0) {
            HStack {
                Text(page.title)
                    .font(.system(.title, design: .rounded).weight(.heavy))
                    .foregroundStyle(.white)

                Spacer()

                if artShowSlides(artworks).count >= 2 {
                    Button {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        showingArtShow = true
                    } label: {
                        Image(systemName: "play.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(Color.paletteGreen, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .roundHover()
                    .keyboardShortcut("p", modifiers: [.command, .shift])
                    .help("Art Show")
                    .accessibilityLabel("Art Show")
                }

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
                .help("Close")
                .accessibilityLabel("Close")
            }
            .padding(.horizontal, 24)
            .padding(.top, 22)
            .padding(.bottom, 12)

            ScrollView {
                LazyVGrid(columns: columns, spacing: 22) {
                    if page != .scanned {
                        newCard
                            .dealIn(order: 0, dealt: dealt)
                    }

                    ForEach(Array(artworks.enumerated()), id: \.element.id) { index, artwork in
                        artworkCard(artwork, number: artworks.count - index)
                            .dealIn(order: index + 1, dealt: dealt)
                            .transition(.scale(scale: 0.5).combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
            }
            .scrollIndicators(.hidden)
            .simultaneousGesture(tilePinch, isEnabled: isRoomy)
        }
        .background(Evening.backdrop.ignoresSafeArea())
        .onAppear { dealt = true }
        // Just this page's drawings. A break closes the gallery, and the show along with it.
        .fullScreenCover(isPresented: $showingArtShow) {
            ArtShowView(slides: artShowSlides(artworks)) {
                showingArtShow = false
            }
        }
        .sheet(item: $voiceNote) { picture in
            VoiceNoteView(artworkID: picture.id, picture: picture.image) { voiceNote = nil }
                .presentationDetents([.large])
                .presentationBackground(Evening.backdrop)
        }
        .fullScreenCover(item: $puzzle) { picture in
            PuzzleView(image: picture.image) { puzzle = nil }
        }
        .alert("Delete this picture?", isPresented: deleteAlertShown, presenting: pendingDelete) { artwork in
            Button("Delete", role: .destructive) {
                withAnimation { artworkStore.moveToTrash(artwork.id) }
            }
            Button("Keep It", role: .cancel) { }
        } message: { _ in
            Text("A grown-up can bring it back for 30 days.")
        }
    }

    /// Every slide is the same page, so the name under each picture is left out.
    private func artShowSlides(_ artworks: [Artwork]) -> [ArtShowView.Slide] {
        artworks.compactMap { artwork in
            artworkStore.preview(for: artwork).map { ArtShowView.Slide(id: artwork.id, image: $0, title: "") }
        }
    }

    private var deleteAlertShown: Binding<Bool> {
        Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }
        )
    }

    private var newCard: some View {
        Button(action: onNew) {
            card {
                SVGThumbnailView(page: page)
                    .padding(12)
                    .opacity(0.45)

                Image(systemName: "plus")
                    .font(.system(size: 30, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 64, height: 64)
                    .background(Color.softOrange, in: Circle())
                    .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
                    // A slow, gentle pulse that invites a fresh start.
                    .phaseAnimator(reduceMotion ? [1.0] : [1.0, 1.1]) { plus, scale in
                        plus.scaleEffect(scale)
                    } animation: { _ in
                        .easeInOut(duration: 1.1)
                    }
            }
        }
        .buttonStyle(SquishButtonStyle())
        // ⌘N starts a fresh drawing of this page, like the + card.
        .keyboardShortcut("n", modifiers: .command)
        .help("New picture")
        .accessibilityLabel("New picture")
    }

    private func artworkCard(_ artwork: Artwork, number: Int) -> some View {
        Button {
            onOpen(artwork)
        } label: {
            card {
                if artwork.isFinished {
                    FinishedStar()
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .zIndex(1)
                } else if let progress = artwork.progress, progress > 0, progress < 1 {
                    // How far along it is: a brush in a ring that fills as the picture does.
                    Image(systemName: "paintbrush.pointed.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 30, height: 30)
                        .background(Color.softOrange, in: Circle())
                        .overlay { ProgressRing(progress: progress) }
                        .padding(10)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .zIndex(1)
                }

                if let preview = artworkStore.preview(for: artwork) {
                    Image(uiImage: preview)
                        .resizable()
                        .scaledToFit()
                        .padding(12)
                } else {
                    SVGThumbnailView(page: page)
                        .padding(12)
                }

                // When it was last colored: "today", "yesterday", "3 days ago".
                Text(Self.whenColored(artwork.updated))
                    .font(.system(.caption, design: .rounded).weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.appLavender.opacity(0.85), in: Capsule())
                    .padding(8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .accessibilityHidden(true)
            }
        }
        .buttonStyle(SquishButtonStyle())
        .contextMenu {
            ArtworkMenu(artwork: artwork, artworkStore: artworkStore) {
                pendingDelete = artwork
            }
        }
        .accessibilityLabel("Picture \(number)")
        .accessibilityValue(artwork.isFinished ? Text("Finished") : progressText(artwork.progress))
        // The delete button sits outside the card's button so a tap on it never opens the drawing.
        .overlay(alignment: .topTrailing) {
            Button {
                pendingDelete = artwork
            } label: {
                Image(systemName: "trash.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(Color.black.opacity(0.35), in: Circle())
                    .padding(8)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Delete picture \(number)")
        }
        // Talking Pictures: the artist's own words about a finished picture.
        .overlay(alignment: .bottomLeading) {
            if artwork.isFinished, talkingPictures || voiceNotes.has(artwork.id) {
                Button {
                    if voiceNotes.has(artwork.id) && !talkingPictures {
                        voiceNotes.play(artwork.id)
                    } else {
                        voiceNote = PuzzlePicture(id: artwork.id, image: artworkStore.preview(for: artwork) ?? UIImage())
                    }
                } label: {
                    Image(systemName: voiceNotes.has(artwork.id) ? "speaker.wave.2.fill" : "mic.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Color.paletteRed, in: Circle())
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                        .symbolEffect(.variableColor.iterative, isActive: voiceNotes.playing == artwork.id)
                        .padding(6)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(voiceNotes.has(artwork.id) ? Text("Hear what you said") : Text("Tell us about your picture!"))
            }
        }
        // A finished picture can be played as a jigsaw.
        .overlay(alignment: .bottomTrailing) {
            if artwork.isFinished, let preview = artworkStore.preview(for: artwork) {
                Button {
                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                    puzzle = PuzzlePicture(id: artwork.id, image: preview)
                } label: {
                    Image(systemName: "puzzlepiece.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Color.paletteGreen, in: Circle())
                        .overlay(Circle().stroke(.white, lineWidth: 2))
                        .padding(6)
                }
                .buttonStyle(.plain)
                .help("Make a puzzle")
                .accessibilityLabel("Make a puzzle")
            }
        }
    }

    private func progressText(_ progress: Double?) -> Text {
        guard let progress, progress > 0, progress < 1 else { return Text(verbatim: "") }
        return Text("\(Int((progress * 100).rounded()))% colored")
    }

    /// "today" and "yesterday" by name, then how many days ago, in the device's language.
    /// Counted in calendar days, so last night's drawing says "yesterday" even if it was 10 hours ago.
    static func whenColored(_ date: Date, now: Date = .now) -> String {
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
        return relativeDays.localizedString(from: DateComponents(day: -max(0, days)))
    }

    /// Made once: building a formatter for every card on every redraw is slow.
    private static let relativeDays: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.dateTimeStyle = .named
        formatter.unitsStyle = .full
        return formatter
    }()

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.white)
                .shadow(color: .black.opacity(0.18), radius: 6, y: 5)

            content()
        }
        .aspectRatio(0.82, contentMode: .fit)
        .contentShape(.hoverEffect, RoundedRectangle(cornerRadius: 18, style: .continuous))
        .hoverEffect(.lift)
    }
}

/// A drawing opened as a puzzle.
struct PuzzlePicture: Identifiable {
    let id: UUID
    let image: UIImage
}

/// A gold star for a picture the artist finished and saved to Photos.
struct FinishedStar: View {
    var body: some View {
        Image(systemName: "star.fill")
            .font(.system(size: 15, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 32, height: 32)
            .background(Color(red: 0.98, green: 0.72, blue: 0.10), in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
            .accessibilityHidden(true)
    }
}

private struct DealIn: ViewModifier {
    let order: Int
    let dealt: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let hidden = !dealt && !reduceMotion
        content
            .scaleEffect(hidden ? 0.7 : 1)
            .offset(y: hidden ? 24 : 0)
            .opacity(hidden ? 0 : 1)
            // Only the first dozen wait their turn, so a long gallery never keeps anyone waiting.
            .animation(.spring(response: 0.45, dampingFraction: 0.7).delay(Double(min(order, 12)) * 0.05), value: dealt)
    }
}

extension View {
    /// Cards that deal in one after another, like a hand of cards, once `dealt` turns true.
    /// Cards that scroll into view later are already in place.
    func dealIn(order: Int, dealt: Bool) -> some View {
        modifier(DealIn(order: order, dealt: dealt))
    }
}
