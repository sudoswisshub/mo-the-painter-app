import SwiftUI

struct ColoringLibraryView: View {
    @State private var selectedCategory = ColoringCategory.opening()
    /// The "My Art" tab: every drawing, newest first. Only offered once there is a drawing to show.
    @State private var showingMyArt = false
    /// The Favorites tab: pages the child marked with a heart. Only offered once there is one.
    @State private var showingFavorites = false
    /// The New tab: pages from this update nobody has colored yet.
    @State private var showingNew = false
    /// Favorite pages, newest first, as comma-separated raw values.
    @AppStorage(ArtworkStore.favoritesKey) private var favoritesRaw = ""
    @AppStorage(HiddenPages.key) private var hiddenRaw = ""
    @AppStorage(WhatsNewView.seenKey) private var whatsNewSeen = ""
    /// Read so the library redraws when a grown-up sets the name My Name is made from.
    @AppStorage(PictureSignature.nameKey) private var artistName = ""
    @AppStorage(SoundEffects.enabledKey) private var soundEnabled = true
    @State private var showingGrownUps = false
    @State private var showingArtShow = false
    @State private var showingWorld = false
    /// A finished drawing played as a puzzle, or getting a Talking Pictures recording, from My Art's menu.
    @State private var puzzle: PuzzlePicture?
    @State private var voiceNote: PuzzlePicture?
    @AppStorage(VoiceNotes.enabledKey) private var talkingPictures = false
    @State private var showingStickers = false
    @State private var showingSearch = false
    @State private var stickerBook = StickerBook.shared
    /// The sticker greeted over the library just after it was earned.
    @State private var arrivedSticker: Sticker?
    /// A drawing in My Art waiting for the delete confirmation.
    @State private var pendingDelete: Artwork?
    @State private var surpriseRolls = 0
    @State private var isRolling = false
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.isOnBreak) private var isOnBreak
    @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows
    @Environment(\.openWindow) private var openWindow
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    let artworkStore: ArtworkStore
    let onSelectPage: (ColoringPage) -> Void
    let onOpenArtwork: (Artwork) -> Void

    /// A full-screen iPad (or a wide Stage Manager window): bigger tiles and controls.
    /// iPhones in landscape are regular width but compact height, so they keep the smaller layout.
    private var isRoomy: Bool {
        horizontalSizeClass == .regular && verticalSizeClass == .regular
    }

    private var isMyArtShown: Bool {
        showingMyArt && !artworkStore.artworks.isEmpty
    }

    private var favorites: [ColoringPage] {
        let hidden = HiddenPages.pages(from: hiddenRaw)
        return favoritesRaw.split(separator: ",").compactMap { ColoringPage(rawValue: String($0)) }.filter { !hidden.contains($0) }
    }

    /// A category's pages without the ones a grown-up hid.
    private func pages(in category: ColoringCategory) -> [ColoringPage] {
        let hidden = HiddenPages.pages(from: hiddenRaw)
        return category.pages.filter { !hidden.contains($0) }
    }

    /// Categories with something left to show; Draw always has its blank page.
    private var shownCategories: [ColoringCategory] {
        ColoringCategory.allCases.filter { !pages(in: $0).isEmpty }
    }

    /// The picked category, or the first one still shown if a grown-up hid every page in it.
    private var shownCategory: ColoringCategory {
        shownCategories.contains(selectedCategory) ? selectedCategory : (shownCategories.first ?? .draw)
    }

    /// New pages not started yet, in the library's own order. Hidden and unavailable ones stay out.
    private var newPages: [ColoringPage] {
        let hidden = HiddenPages.pages(from: hiddenRaw)
        // One pass over the drawings, not one per page, since the tabs and the grid all ask for this.
        let started = Set(artworkStore.artworks.map(\.pageID))
        var seen: Set<ColoringPage> = []
        return ColoringCategory.allCases.flatMap { $0.pages }
            .filter { page in
                ColoringPage.newInThisVersion.contains(page) && !started.contains(page.rawValue)
                    && !hidden.contains(page) && page.isAvailable
                    // A page listed in two groups (the heart pattern) shows once.
                    && seen.insert(page).inserted
            }
    }

    private var isNewShown: Bool {
        showingNew && !isMyArtShown && !isFavoritesShown && !newPages.isEmpty
    }

    private var isFavoritesShown: Bool {
        showingFavorites && !isMyArtShown && !favorites.isEmpty
    }

    private func toggleFavorite(_ page: ColoringPage) {
        var list = favorites.filter { $0 != page }
        let adding = list.count == favorites.count
        if adding {
            list.insert(page, at: 0)
        }
        withAnimation(.spring(duration: 0.3)) {
            favoritesRaw = list.map(\.rawValue).joined(separator: ",")
        }
        UIImpactFeedbackGenerator(style: adding ? .medium : .light).impactOccurred()
    }

    /// Tile size on iPad, set by pinching the library: 1 is the standard size.
    @AppStorage("ColorBuddySwift.libraryTileScale") private var tileScale = 1.0
    /// The scale while fingers are still on the glass, so tiles follow the pinch live.
    @State private var pinchScale: CGFloat = 1

    private static let tileScales: ClosedRange<Double> = 0.75...1.6

    private var liveTileScale: Double {
        min(max(tileScale * Double(pinchScale), Self.tileScales.lowerBound), Self.tileScales.upperBound)
    }

    private var columns: [GridItem] {
        let scale = isRoomy ? liveTileScale : 1
        return isRoomy
            ? [GridItem(.adaptive(minimum: 165 * scale, maximum: 215 * scale), spacing: 34)]
            : [GridItem(.adaptive(minimum: 110, maximum: 140), spacing: 26)]
    }

    /// iPad: spread two fingers on the library for bigger pictures, pinch for more of them at once.
    private var tilePinch: some Gesture {
        MagnifyGesture()
            .onChanged { value in pinchScale = value.magnification }
            .onEnded { value in
                let settled = min(max(tileScale * Double(value.magnification), Self.tileScales.lowerBound), Self.tileScales.upperBound)
                withAnimation(.spring(duration: 0.3)) {
                    tileScale = settled
                    pinchScale = 1
                }
            }
    }

    private var controlSize: CGFloat { isRoomy ? 58 : 48 }

    /// Which tab's pictures the grid shows: My Art, Favorites, New or a group.
    private var gridKey: String {
        isMyArtShown ? Self.myArtID : (isFavoritesShown ? Self.favoritesID : (isNewShown ? Self.newID : shownCategory.id))
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let myArtID = "myArt"
    private static let favoritesID = "favorites"
    private static let newID = "new"

    var body: some View {
        libraryContent
            .focusedSceneValue(\.libraryMenuActions, menuActions)
            // An overlay rather than a full-screen cover, so the break reminder still shows on top of it.
            .overlay {
                if showingArtShow {
                    ArtShowView(slides: artShowSlides) {
                        withAnimation(.easeInOut(duration: 0.35)) { showingArtShow = false }
                    }
                    .transition(.opacity)
                }
            }
            .overlay {
                if showingWorld {
                    ColorWorldView(artworkStore: artworkStore) {
                        withAnimation(.easeInOut(duration: 0.35)) { showingWorld = false }
                    }
                    .transition(.opacity)
                }
            }
            .overlay(alignment: .bottom) {
                if let sticker = arrivedSticker {
                    NewStickerBanner(sticker: sticker, onOpen: openStickers)
                        .padding(.bottom, 24)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .sheet(isPresented: $showingSearch) {
                PageSearchView(artworkStore: artworkStore, onPick: openFound) { showingSearch = false }
                    .presentationBackground(Evening.backdrop)
                    .pageSizedSheet()
            }
            .fullScreenCover(item: $puzzle) { picture in
                PuzzleView(image: picture.image) { puzzle = nil }
            }
            .sheet(item: $voiceNote) { picture in
                VoiceNoteView(artworkID: picture.id, picture: picture.image) { voiceNote = nil }
                    .presentationBackground(Evening.backdrop)
            }
            .sheet(isPresented: $showingStickers) {
                StickerBookView { showingStickers = false }
                    .presentationBackground(Evening.backdrop)
                    .pageSizedSheet()
            }
            .onAppear {
                stickerBook.update(from: artworkStore.artworks)
                FridgeDoor.update(from: artworkStore)
            }
            .onChange(of: artworkStore.artworks) {
                stickerBook.update(from: artworkStore.artworks)
                FridgeDoor.update(from: artworkStore)
            }
            // Previews load after launch; the widget waits for them.
            .onChange(of: artworkStore.previews.count) { FridgeDoor.update(from: artworkStore) }
            .onChange(of: stickerBook.arrivals) { greetNewSticker() }
            // Siri or Shortcuts asked for the Art Show: it plays once there are two drawings to show.
            .onChange(of: ExternalPageRequests.shared.artShowRequested, initial: true) { _, requested in
                guard requested, !isOnBreak else { return }
                ExternalPageRequests.shared.artShowRequested = false
                guard artShowSlides.count >= 2 else { return }
                showingMyArt = true
                showingFavorites = false
                showingNew = false
                startArtShow()
            }
            // Siri or Shortcuts asked for the sticker book.
            .onChange(of: ExternalPageRequests.shared.stickerBookRequested, initial: true) { _, requested in
                guard requested, !isOnBreak else { return }
                ExternalPageRequests.shared.stickerBookRequested = false
                showingStickers = true
            }
            // Siri or Shortcuts asked to keep coloring: back into the last drawing if it is still recent,
            // otherwise a surprise picture, so the request never ends in nothing.
            .onChange(of: ExternalPageRequests.shared.keepColoringRequested, initial: true) { _, requested in
                guard requested, !isOnBreak else { return }
                ExternalPageRequests.shared.keepColoringRequested = false
                if let artwork = continueArtwork {
                    onOpenArtwork(artwork)
                } else if let page = ColoringPage.surprisePick(in: artworkStore) {
                    ExternalPageRequests.shared.request(page)
                }
            }
            .onChange(of: isOnBreak) { _, onBreak in
                if onBreak {
                    showingStickers = false
                    showingSearch = false
                    puzzle = nil
                    voiceNote = nil
                }
            }
            .sheet(isPresented: $showingGrownUps) {
                // Page-sized on iPad: the settings list is long, and Share Pictures shows bigger cards.
                GrownUpsView(artworkStore: artworkStore)
                    .pageSizedSheet()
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

    private var deleteAlertShown: Binding<Bool> {
        Binding(
            get: { pendingDelete != nil },
            set: { if !$0 { pendingDelete = nil } }
        )
    }

    private var libraryContent: some View {
        GeometryReader { proxy in
            let narrow = proxy.size.width < 500
            let edge: CGFloat = narrow ? 16 : (isRoomy ? 36 : 28)
            // iPhone Duo, opened and on its side, keeps a strip down the trailing edge for the clock and Wi-Fi, and
            // nothing on the leading edge (an ordinary iPhone on its side is inset equally on both). The buttons
            // stand in that strip, under the Wi-Fi, so the top row is left to the tabs.
            let railWidth = proxy.safeAreaInsets.trailing
            let sideRail = railWidth >= 44 && proxy.safeAreaInsets.leading < 1

            ZStack {
                LibraryBackground()
                    .ignoresSafeArea()

                VStack(spacing: narrow ? 16 : 24) {
                    // Narrow windows (iPhone portrait, iPad Split View or Slide Over) give the tabs a row of their own,
                    // so more than one category shows; wider ones keep everything on one line.
                    Group {
                        if narrow {
                            VStack(spacing: 12) {
                                if !sideRail {
                                    HStack(spacing: 10) {
                                        Spacer(minLength: 0)
                                        actionButtons(vertical: false)
                                    }
                                    .padding(.horizontal, edge)
                                }

                                categoryTabs(edge: edge)
                            }
                        } else {
                            HStack(spacing: 0) {
                                categoryTabs(edge: edge)

                                if !sideRail {
                                    actionButtons(vertical: false)
                                        .padding(.trailing, edge)
                                }
                            }
                        }
                    }
                    .padding(.top, narrow ? 12 : 24)

                    ScrollView {
                        if isMyArtShown && artworkStore.artworks.contains(where: \.isFinished) {
                            worldBanner
                                .padding(.horizontal, edge)
                                .padding(.bottom, isRoomy ? 10 : 4)
                                .transition(.scale(scale: 0.9).combined(with: .opacity))
                        }

                        if !isMyArtShown, let artwork = continueArtwork, let preview = artworkStore.preview(for: artwork) {
                            continueBanner(artwork, preview: preview)
                                .padding(.horizontal, edge)
                                .padding(.bottom, isRoomy ? 10 : 4)
                                .transition(.scale(scale: 0.9).combined(with: .opacity))
                        } else if !isMyArtShown, let today = todaysPage {
                            todayBanner(today)
                                .padding(.horizontal, edge)
                                .padding(.bottom, isRoomy ? 10 : 4)
                                .transition(.scale(scale: 0.9).combined(with: .opacity))
                        }

                        if !isMyArtShown {
                            // Side by side when there's room, one above the other on a narrow phone.
                            ViewThatFits(in: .horizontal) {
                                HStack(spacing: 10) {
                                    DailyColorPill(refresh: artworkStore.artworks.filter(\.isFinished).count)
                                    StreakPill()
                                }
                                VStack(spacing: 8) {
                                    DailyColorPill(refresh: artworkStore.artworks.filter(\.isFinished).count)
                                    StreakPill()
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.bottom, isRoomy ? 6 : 2)
                        }

                        // Picking another tab brings its pictures up from just below as the old ones fade.
                        ZStack(alignment: .top) {
                        LazyVGrid(columns: columns, spacing: isRoomy ? 34 : 28) {
                            if isMyArtShown {
                                ForEach(artworkStore.artworks) { artwork in
                                    artworkTile(artwork)
                                }
                            } else if isFavoritesShown {
                                ForEach(favorites) { page in
                                    pageTile(page)
                                }
                            } else if isNewShown {
                                ForEach(newPages) { page in
                                    pageTile(page)
                                }
                            } else {
                                ForEach(pages(in: shownCategory)) { page in
                                    pageTile(page)
                                }
                            }
                        }
                        .id(gridKey)
                        .transition(.asymmetric(
                            insertion: reduceMotion ? .opacity : .opacity.combined(with: .offset(y: 28)),
                            removal: .opacity
                        ))
                        }
                        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: gridKey)
                        // Very wide windows (a 13-inch iPad in landscape) keep the grid from stretching edge to edge.
                        .frame(maxWidth: isRoomy ? 1180 : .infinity)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, proxy.size.width > 700 && !isRoomy ? 120 : edge)
                        .padding(.vertical, 10)
                    }
                    .scrollIndicators(.hidden)
                    // Only where the grid is roomy (a full-size iPad window); phones keep their fixed grid.
                    .simultaneousGesture(tilePinch, isEnabled: isRoomy)
                }
            }
            .overlay(alignment: .topTrailing) {
                if sideRail {
                    actionButtons(vertical: true)
                        .environment(\.inStatusRail, true)
                        .frame(width: railWidth)
                        // Clear of the clock and Wi-Fi, which the system draws at the top of the strip.
                        // They reach further down on the folded cover screen, where the camera sits above them.
                        .padding(.top, narrow ? Self.coverRailStatusHeight : Self.railStatusHeight)
                        // Out of the safe area, into the strip itself, on the clock and Wi-Fi's centre line.
                        .offset(x: railWidth - Self.railStatusShift)
                }
            }
            .animation(.spring(duration: 0.3), value: artworkStore.artworks.isEmpty)
            .animation(.spring(duration: 0.3), value: isMyArtShown)
            .animation(.spring(duration: 0.3), value: continueArtwork?.id)
            .animation(.spring(duration: 0.3), value: todaysPage)
            .animation(.spring(duration: 0.3), value: favorites.isEmpty)
            .animation(.spring(duration: 0.3), value: newPages.isEmpty)
        }
    }

    /// The newest drawing, while it is unfinished and was colored in the last few days:
    /// the one a child most likely wants to get back to.
    private var continueArtwork: Artwork? {
        guard let newest = artworkStore.artworks.first, !newest.isFinished, newest.page != nil else { return nil }
        return newest.updated > Date.now.addingTimeInterval(-3 * 24 * 60 * 60) ? newest : nil
    }

    /// "Keep Coloring": one tap back into the last drawing, from any tab.
    /// Opens Color World, where every finished picture comes to life.
    private var worldBanner: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            withAnimation(.easeInOut(duration: 0.4)) { showingWorld = true }
        } label: {
            HStack(spacing: isRoomy ? 18 : 12) {
                Image(systemName: "globe.europe.africa.fill")
                    .font(.system(size: isRoomy ? 34 : 28, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: isRoomy ? 72 : 54, height: isRoomy ? 72 : 54)
                    .background(Color.paletteGreen.gradient, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Color World")
                        .font(.system(size: isRoomy ? 24 : 19, weight: .heavy, design: .rounded))
                    Text("See your pictures come alive")
                        .font(.system(size: isRoomy ? 17 : 15, weight: .semibold, design: .rounded))
                        .opacity(0.85)
                }
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

                Spacer(minLength: 8)

                Image(systemName: "play.fill")
                    .font(.system(size: isRoomy ? 22 : 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: isRoomy ? 52 : 44, height: isRoomy ? 52 : 44)
                    .background(Color.paletteBlue, in: Circle())
            }
            .padding(isRoomy ? 12 : 9)
            .background(Color.black.opacity(0.16), in: RoundedRectangle(cornerRadius: isRoomy ? 26 : 22, style: .continuous))
            .frame(maxWidth: 560)
            .contentShape(.hoverEffect, RoundedRectangle(cornerRadius: isRoomy ? 26 : 22, style: .continuous))
            .hoverEffect(.lift)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Color World"))
        .accessibilityHint(Text("See your pictures come alive"))
        .accessibilityAddTraits(.isButton)
    }

    private func puzzleAction(for artwork: Artwork) -> (() -> Void)? {
        guard artwork.isFinished, let preview = artworkStore.preview(for: artwork) else { return nil }
        return { puzzle = PuzzlePicture(id: artwork.id, image: preview) }
    }

    private func openVoiceNote(for artwork: Artwork) {
        voiceNote = PuzzlePicture(id: artwork.id, image: artworkStore.preview(for: artwork) ?? UIImage())
    }

    private func continueBanner(_ artwork: Artwork, preview: UIImage) -> some View {
        let title = artwork.page?.title ?? ""
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            onOpenArtwork(artwork)
        } label: {
            HStack(spacing: isRoomy ? 18 : 12) {
                Image(uiImage: preview)
                    .resizable()
                    .scaledToFit()
                    .padding(4)
                    .frame(width: isRoomy ? 72 : 54, height: isRoomy ? 88 : 66)
                    .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Keep Coloring")
                        .font(.system(size: isRoomy ? 24 : 19, weight: .heavy, design: .rounded))
                    Text(title)
                        .font(.system(size: isRoomy ? 17 : 15, weight: .semibold, design: .rounded))
                        .opacity(0.85)
                }
                .foregroundStyle(.white)
                .lineLimit(1)

                Spacer(minLength: 8)

                Image(systemName: "paintbrush.pointed.fill")
                    .font(.system(size: isRoomy ? 22 : 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: isRoomy ? 52 : 44, height: isRoomy ? 52 : 44)
                    .background(Color.softOrange, in: Circle())
            }
            .padding(isRoomy ? 12 : 9)
            .background(Color.black.opacity(0.16), in: RoundedRectangle(cornerRadius: isRoomy ? 26 : 22, style: .continuous))
            .frame(maxWidth: 560)
            .contentShape(.hoverEffect, RoundedRectangle(cornerRadius: isRoomy ? 26 : 22, style: .continuous))
            .hoverEffect(.lift)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Keep Coloring"))
        .accessibilityValue(Text(verbatim: title))
        .accessibilityAddTraits(.isButton)
    }

    /// The picture of the day, while nobody has started it and a grown-up hasn't hidden it.
    private var todaysPage: ColoringPage? {
        let today = ColoringPage.pageOfTheDay()
        let hidden = HiddenPages.pages(from: hiddenRaw)
        return artworkStore.isStarted(today) || hidden.contains(today) ? nil : today
    }

    /// "Today's picture": the page of the day, one tap away from any tab.
    private func todayBanner(_ page: ColoringPage) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            onSelectPage(page)
        } label: {
            HStack(spacing: isRoomy ? 18 : 12) {
                SVGThumbnailView(page: page)
                    .padding(4)
                    .frame(width: isRoomy ? 72 : 54, height: isRoomy ? 88 : 66)
                    .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Today's Picture")
                        .font(.system(size: isRoomy ? 24 : 19, weight: .heavy, design: .rounded))
                    Text(page.title)
                        .font(.system(size: isRoomy ? 17 : 15, weight: .semibold, design: .rounded))
                        .opacity(0.85)
                }
                .foregroundStyle(.white)
                .lineLimit(1)

                Spacer(minLength: 8)

                Image(systemName: "sun.max.fill")
                    .font(.system(size: isRoomy ? 24 : 20, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: isRoomy ? 52 : 44, height: isRoomy ? 52 : 44)
                    .background(Color(red: 1.0, green: 0.62, blue: 0.12), in: Circle())
            }
            .padding(isRoomy ? 12 : 9)
            .background(Color.black.opacity(0.16), in: RoundedRectangle(cornerRadius: isRoomy ? 26 : 22, style: .continuous))
            .frame(maxWidth: 560)
            .contentShape(.hoverEffect, RoundedRectangle(cornerRadius: isRoomy ? 26 : 22, style: .continuous))
            .hoverEffect(.lift)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Today's Picture"))
        .accessibilityValue(Text(verbatim: page.title))
        .accessibilityAddTraits(.isButton)
    }

    /// How far down iPhone Duo's side strip the clock and Wi-Fi reach, opened and folded.
    /// The system doesn't report it.
    private static let railStatusHeight: CGFloat = 108
    private static let coverRailStatusHeight: CGFloat = 164
    /// The clock and Wi-Fi sit this far towards the content from the middle of the strip.
    private static let railStatusShift: CGFloat = 6

    private func actionButtons(vertical: Bool) -> some View {
        let layout = vertical ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 10))
        return layout {
            if showsArtShowButton {
                artShowButton
                    .transition(.scale.combined(with: .opacity))
            }
            // Not in My Art, where the Art Show button takes its place, so the row still fits an iPhone.
            if !isMyArtShown {
                searchButton
                    .transition(.scale.combined(with: .opacity))
            }
            surpriseButton
            stickerButton
            soundButton
            grownUpsButton
        }
    }

    /// The category tabs (and My Art). They scroll sideways when they don't all fit.
    private func categoryTabs(edge: CGFloat) -> some View {
        ScrollViewReader { scroller in
            ScrollView(.horizontal) {
                HStack(spacing: isRoomy ? 14 : 12) {
                    if !favorites.isEmpty {
                        favoritesButton
                            .id(Self.favoritesID)
                            .transition(.scale.combined(with: .opacity))
                    }

                    if !newPages.isEmpty {
                        newButton
                            .id(Self.newID)
                            .transition(.scale.combined(with: .opacity))
                    }

                    ForEach(shownCategories) { category in
                        categoryButton(category)
                            .id(category.id)
                    }

                    if !artworkStore.artworks.isEmpty {
                        myArtButton
                            .id(Self.myArtID)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(.horizontal, edge)
                // Room for the new-pages sparkles above a tab, which the scroll view would otherwise clip.
                .padding(.vertical, 6)
            }
            .scrollIndicators(.hidden)
            // Tabs fade out at the edges, so one cut off by the buttons clearly continues.
            .mask {
                HStack(spacing: 0) {
                    // Narrower than the smallest edge padding (16), so the first tab is never faded.
                    LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 14)
                    Rectangle()
                    LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 32)
                }
            }
            // A tab picked by Surprise me (or half hidden when tapped) slides fully into view.
            .onChange(of: gridKey) { _, id in
                withAnimation(.easeInOut(duration: 0.25)) {
                    scroller.scrollTo(id, anchor: .center)
                }
            }
            // The Art Show button arrives with My Art and narrows the tabs, which can push My Art
            // partly behind the buttons; once the new layout is in, slide it back into view.
            // (Scrolling straight away, from a width change, runs before the layout settles.)
            .onChange(of: showsArtShowButton) { _, shown in
                guard shown else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        scroller.scrollTo(Self.myArtID, anchor: .center)
                    }
                }
            }
        }
    }

    /// Opens a random page, preferring ones the child hasn't colored yet.
    private var surpriseButton: some View {
        Button(action: surprise) {
            ControlFace(systemName: "dice.fill", size: controlSize, scale: 0.42, fill: Color.softOrange)
                .symbolEffect(.bounce, value: surpriseRolls)
        }
        .controlButton(tint: .softOrange)
        .roundHover()
        .keyboardShortcut(.onlyWithoutMenuBar("r", modifiers: .command))
        .disabled(isRolling)
        .help("Surprise me")
        .accessibilityLabel("Surprise me")
    }

    /// Opens Find a Picture.
    private var searchButton: some View {
        Button(action: openSearch) {
            ControlFace(systemName: "magnifyingglass", size: controlSize, scale: 0.4, fill: Color.black.opacity(0.18))
        }
        .controlButton()
        .roundHover()
        .keyboardShortcut(.onlyWithoutMenuBar("f", modifiers: .command))
        .help("Find a picture")
        .accessibilityLabel("Find a picture")
    }

    private func openSearch() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        showingSearch = true
    }

    /// A picture picked in Find a Picture: the library lands on its group, then the page opens
    /// once the sheet has gone.
    private func openFound(_ page: ColoringPage) {
        showingSearch = false
        if let category = ColoringCategory.allCases.first(where: { $0.pages.contains(page) }) {
            selectedCategory = category
            showingMyArt = false
            showingFavorites = false
            showingNew = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            onSelectPage(page)
        }
    }

    /// Opens the sticker book. A red dot counts stickers earned since it was last opened.
    private var stickerButton: some View {
        Button(action: openStickers) {
            ControlFace(systemName: "star.square.on.square.fill", size: controlSize, scale: 0.4, fill: Color.palettePurple)
                .symbolEffect(.bounce, value: stickerBook.arrivals)
        }
        .controlButton(tint: .palettePurple)
        .overlay(alignment: .topTrailing) {
            if !stickerBook.unseen.isEmpty {
                Text("\(stickerBook.unseen.count)")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(minWidth: 22, minHeight: 22)
                    .background(Color.paletteRed, in: Circle())
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    .offset(x: 4, y: -4)
                    .transition(.scale)
                    .allowsHitTesting(false)
            }
        }
        .roundHover()
        .keyboardShortcut(.onlyWithoutMenuBar("s", modifiers: [.command, .shift]))
        .help("Sticker Book")
        .accessibilityLabel("Sticker Book")
        .accessibilityValue(stickerBook.unseen.isEmpty ? Text("") : Text("\(stickerBook.unseen.count) new"))
    }

    private func openStickers() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.easeInOut(duration: 0.3)) { arrivedSticker = nil }
        showingStickers = true
    }

    /// Shows the newest unseen sticker for a few seconds, then lets it go; the button's dot stays.
    private func greetNewSticker() {
        guard !showingStickers, let sticker = Sticker.allCases.last(where: stickerBook.unseen.contains) else { return }
        withAnimation(.spring(duration: 0.5)) { arrivedSticker = sticker }
        UIAccessibility.post(notification: .announcement, argument: String(localized: "New sticker!") + " " + sticker.title)
        ColorSpeaker.shared.say(String(localized: "New sticker!") + " " + sticker.title)
        Task {
            try? await Task.sleep(for: .seconds(5))
            if arrivedSticker == sticker {
                withAnimation(.easeInOut(duration: 0.4)) { arrivedSticker = nil }
            }
        }
    }

    private var showsArtShowButton: Bool {
        isMyArtShown && artShowSlides.count >= 2
    }

    /// Colored drawings for the Art Show, newest first. The blank page has no name worth showing.
    private var artShowSlides: [ArtShowView.Slide] {
        artworkStore.artworks.compactMap { artwork in
            guard let image = artworkStore.preview(for: artwork) else { return nil }
            let title = artwork.page.flatMap { $0 == .blank ? nil : $0.title } ?? ""
            return ArtShowView.Slide(id: artwork.id, image: image, title: title)
        }
    }

    /// Plays every drawing as a slideshow. Offered in My Art once there are two or more to show.
    private var artShowButton: some View {
        Button(action: startArtShow) {
            ControlFace(systemName: "play.fill", size: controlSize, scale: 0.38, fill: Color.paletteGreen)
        }
        .controlButton(tint: .paletteGreen)
        .roundHover()
        .help("Art Show")
        .accessibilityLabel("Art Show")
    }

    private var grownUpsButton: some View {
        Button {
            showingGrownUps = true
        } label: {
            ControlFace(systemName: "gearshape.fill", size: controlSize, scale: 0.38, fill: Color.black.opacity(0.18))
        }
        .controlButton()
        // A dot for grown-ups until they've read What's New in this update.
        .overlay(alignment: .topTrailing) {
            if whatsNewSeen != WhatsNewView.edition {
                Circle()
                    .fill(Color.palettePink)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    .frame(width: 14, height: 14)
                    .offset(x: 2, y: -2)
                    .allowsHitTesting(false)
            }
        }
        .roundHover()
        .help("For grown-ups")
        .accessibilityLabel("For grown-ups")
    }

    private func startArtShow() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.easeInOut(duration: 0.4)) { showingArtShow = true }
    }

    /// What the Pictures menu (the iPad menu bar, or holding ⌘) can do right now. Nothing while a
    /// sheet or the Art Show covers the library, so a shortcut never acts behind them.
    private var menuActions: LibraryMenuActions {
        let covered = isOnBreak || showingGrownUps || showingArtShow || showingWorld || showingStickers || showingSearch || puzzle != nil || voiceNote != nil || pendingDelete != nil
        return LibraryMenuActions(
            surprise: covered || isRolling ? nil : surprise,
            artShow: covered || !showsArtShowButton ? nil : startArtShow,
            stickers: covered ? nil : openStickers,
            search: covered ? nil : openSearch,
            grownUps: covered ? nil : { showingGrownUps = true }
        )
    }

    private func surprise() {
        guard let page = ColoringPage.surprisePick(in: artworkStore) else { return }

        isRolling = true
        surpriseRolls += 1
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        // Coming back from the page lands on its category.
        if let category = ColoringCategory.allCases.first(where: { $0.pages.contains(page) }) {
            selectedCategory = category
            showingMyArt = false
            showingFavorites = false
            showingNew = false
        }
        // Let the dice bounce before the page opens.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            isRolling = false
            onSelectPage(page)
        }
    }

    private var soundButton: some View {
        Button {
            soundEnabled.toggle()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            ControlFace(systemName: soundEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill", size: controlSize, scale: 0.38, fill: Color.black.opacity(0.18))
                .contentTransition(.symbolEffect(.replace))
        }
        .controlButton()
        .roundHover()
        .help("Sounds")
        .accessibilityLabel("Sounds")
        .accessibilityValue(soundEnabled ? Text("On") : Text("Off"))
    }

    private func categoryButton(_ category: ColoringCategory) -> some View {
        // With a keyboard: ⌘1 for the first category, ⌘2 for the next, and so on; My Art comes right after.
        let number = (ColoringCategory.allCases.firstIndex(of: category) ?? 0) + 1
        return tabButton(
            title: category.title,
            systemName: category.symbolName,
            isSelected: !isMyArtShown && !isFavoritesShown && !isNewShown && shownCategory == category,
            shortcut: number <= 9 ? KeyboardShortcut(KeyEquivalent(Character(String(number))), modifiers: .command) : nil,
            // Every page in the category saved with Done earns the tab a star, like each finished page.
            completed: pages(in: category).allSatisfy(artworkStore.isFinished),
            // New pages nobody has colored yet; the dot goes once each one has a drawing.
            hasNew: pages(in: category).contains { ColoringPage.newInThisVersion.contains($0) && !artworkStore.isStarted($0) }
        ) {
            selectedCategory = category
            showingMyArt = false
            showingFavorites = false
            showingNew = false
        }
    }

    /// First in the row, so ⌘0 sits just before the categories' ⌘1.
    private var favoritesButton: some View {
        tabButton(
            title: String(localized: "Favorites"),
            systemName: "heart.fill",
            isSelected: isFavoritesShown,
            shortcut: KeyboardShortcut("0", modifiers: .command)
        ) {
            showingFavorites = true
            showingMyArt = false
            showingNew = false
        }
    }

    /// Every new page in one place, until each has been tried.
    private var newButton: some View {
        tabButton(
            title: String(localized: "New"),
            systemName: "sparkles",
            isSelected: isNewShown
        ) {
            showingNew = true
            showingFavorites = false
            showingMyArt = false
        }
    }

    private var myArtButton: some View {
        let number = ColoringCategory.allCases.count + 1
        return tabButton(
            title: String(localized: "My Art"),
            systemName: "photo.stack.fill",
            isSelected: isMyArtShown,
            shortcut: number <= 9 ? KeyboardShortcut(KeyEquivalent(Character(String(number))), modifiers: .command) : nil
        ) {
            showingMyArt = true
            showingFavorites = false
            showingNew = false
        }
    }

    private func tabButton(
        title: String,
        systemName: String,
        isSelected: Bool,
        shortcut: KeyboardShortcut? = nil,
        completed: Bool = false,
        hasNew: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemName)
                    .font(.system(size: isRoomy ? 20 : 17, weight: .bold))

                Text(title)
                    .font(isRoomy ? .title3.weight(.semibold) : .headline)
                    .lineLimit(1)

                if completed {
                    Image(systemName: "star.fill")
                        .font(.system(size: isRoomy ? 18 : 15, weight: .bold))
                        .foregroundStyle(Color(red: 0.98, green: 0.84, blue: 0.20))
                        .shadow(color: .black.opacity(0.25), radius: 1, y: 1)
                }
            }
            .foregroundStyle(isSelected ? .white : .white.opacity(0.82))
            .padding(.horizontal, isRoomy ? 20 : 16)
            .frame(height: controlSize)
            .background(
                Capsule(style: .continuous)
                    .fill(isSelected ? Color.softOrange : Color.black.opacity(0.18))
            )
            .contentShape(.hoverEffect, Capsule(style: .continuous))
            .overlay(alignment: .topTrailing) {
                // The same pink sparkles as a new page's tile, small, on the tab's corner.
                if hasNew && !completed {
                    Image(systemName: "sparkles")
                        .font(.system(size: isRoomy ? 11 : 9, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: isRoomy ? 22 : 18, height: isRoomy ? 22 : 18)
                        .background(Color.palettePink, in: Circle())
                        .overlay(Circle().stroke(.white, lineWidth: 1.5))
                        .offset(x: 3, y: -3)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .buttonStyle(.plain)
        .hoverEffect(.highlight)
        .keyboardShortcut(shortcut)
        .accessibilityLabel(title)
        .accessibilityValue(completed ? Text("All finished") : (hasNew ? Text("New pages") : Text(verbatim: "")))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func pageTile(_ page: ColoringPage) -> some View {
        let drawingCount = artworkStore.artworks(for: page).count
        let isPageOfTheDay = page == ColoringPage.pageOfTheDay()
        let isNew = ColoringPage.newInThisVersion.contains(page) && drawingCount == 0
        let isFavorite = favorites.contains(page)

        return Button {
            onSelectPage(page)
        } label: {
            tile(title: page.title) {
                if let preview = artworkStore.latestPreview(for: page) {
                    Image(uiImage: preview)
                        .resizable()
                        .scaledToFit()
                        .padding(10)
                } else {
                    SVGThumbnailView(page: page)
                        .padding(10)
                }

                if artworkStore.isFinished(page) {
                    FinishedStar()
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }

                if drawingCount > 0 {
                    // A checkmark for one drawing, the number when there are more.
                    Group {
                        if drawingCount == 1 {
                            Image(systemName: "checkmark")
                        } else {
                            Text(min(drawingCount, 99), format: .number)
                        }
                    }
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(Color.softOrange, in: Circle())
                    .overlay { ProgressRing(progress: latestProgress(of: page)) }
                    .padding(8)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }

                if isPageOfTheDay {
                    PageOfTheDayBadge()
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                }

                if isNew {
                    NewPageBadge()
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }

                if isFavorite {
                    FavoriteBadge()
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                        .transition(.scale.combined(with: .opacity))
                }
            }
        }
        .buttonStyle(.plain)
        // Touch and hold (or a trackpad's secondary click) to add the page to Favorites, or take it out.
        .contextMenu {
            Button {
                toggleFavorite(page)
            } label: {
                if isFavorite {
                    Label("Remove from Favorites", systemImage: "heart.slash")
                } else {
                    Label("Add to Favorites", systemImage: "heart")
                }
            }

            // iPad: color this page in a window of its own, next to this one (Split View or Stage Manager).
            if supportsMultipleWindows {
                Button {
                    openWindow(value: page.rawValue)
                } label: {
                    Label("Open in New Window", systemImage: "plus.rectangle.on.rectangle")
                }
            }
        }
        .accessibilityLabel(page.title)
        .accessibilityValue(
            pageTileValue(drawingCount: drawingCount, isPageOfTheDay: isPageOfTheDay)
                + (isNew ? Text(verbatim: " ") + Text("New") : Text(verbatim: ""))
                + (isFavorite ? Text(verbatim: " ") + Text("Favorite") : Text(verbatim: ""))
                + (latestProgress(of: page).map { $0 > 0 && $0 < 1 ? Text(verbatim: " ") + Text("\(Int(($0 * 100).rounded()))% colored") : Text(verbatim: "") } ?? Text(verbatim: ""))
        )
    }

    /// The newest drawing's progress, while it is still unfinished.
    private func latestProgress(of page: ColoringPage) -> Double? {
        guard let newest = artworkStore.artworks(for: page).first, !newest.isFinished else { return nil }
        return newest.progress
    }

    private func pageTileValue(drawingCount: Int, isPageOfTheDay: Bool) -> Text {
        switch (drawingCount, isPageOfTheDay) {
        case (0, false): Text(verbatim: "")
        case (0, true): Text("Page of the day")
        case (_, false): Text("\(drawingCount) pictures")
        case (_, true): Text("\(drawingCount) pictures") + Text(verbatim: ", ") + Text("Page of the day")
        }
    }

    /// One drawing in "My Art"; it opens straight into that drawing.
    private func artworkTile(_ artwork: Artwork) -> some View {
        let page = artwork.page ?? .blank

        return Button {
            onOpenArtwork(artwork)
        } label: {
            tile(title: page.title) {
                if let preview = artworkStore.preview(for: artwork) {
                    Image(uiImage: preview)
                        .resizable()
                        .scaledToFit()
                        .padding(10)
                } else {
                    SVGThumbnailView(page: page)
                        .padding(10)
                }

                if artwork.isFinished {
                    FinishedStar()
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
        }
        .buttonStyle(.plain)
        .contextMenu {
            ArtworkMenu(
                artwork: artwork,
                artworkStore: artworkStore,
                onDelete: { pendingDelete = artwork },
                onPuzzle: puzzleAction(for: artwork),
                onVoiceNote: talkingPictures && artwork.isFinished ? { openVoiceNote(for: artwork) } : nil
            )
        }
        .accessibilityLabel(page.title)
        .accessibilityValue(artwork.isFinished ? Text("Finished") : Text(verbatim: ""))
    }

    /// A white card with the page's name under it, shared by pages and drawings.
    private func tile<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: isRoomy ? 20 : 16, style: .continuous)
                    .fill(.white)
                    .shadow(color: .black.opacity(0.18), radius: 6, y: 5)

                content()
            }
            .aspectRatio(0.82, contentMode: .fit)
            .contentShape(.hoverEffect, RoundedRectangle(cornerRadius: isRoomy ? 20 : 16, style: .continuous))
            .hoverEffect(.lift)

            Text(title)
                .font(isRoomy ? .headline.weight(.bold) : .subheadline.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(1)
        }
    }
}

extension KeyboardShortcut {
    /// A shortcut for a button whose command also lives in the iPad menu bar (the Pictures and
    /// Coloring menus). On iPad the menu owns the keys, so giving the button the same keys would
    /// clash; an iPhone with a keyboard has no menu bar, so there the button keeps them.
    static func onlyWithoutMenuBar(_ key: KeyEquivalent, modifiers: EventModifiers) -> KeyboardShortcut? {
        UIDevice.current.userInterfaceIdiom == .pad ? nil : KeyboardShortcut(key, modifiers: modifiers)
    }
}

extension View {
    /// The pointer (iPad trackpad or mouse) highlights round buttons as a circle instead of a square.
    func roundHover() -> some View {
        contentShape(.hoverEffect, Circle())
            .hoverEffect(.highlight)
    }

    /// The library's round buttons: drawn by the app in the top row, the system's own glass buttons in
    /// iPhone Duo's side strip.
    func controlButton(tint: Color? = nil) -> some View {
        modifier(ControlButtonStyle(tint: tint))
    }
}

private struct InStatusRailKey: EnvironmentKey {
    static let defaultValue = false
}

private extension EnvironmentValues {
    /// True for the buttons standing in iPhone Duo's side strip, under the clock and Wi-Fi.
    var inStatusRail: Bool {
        get { self[InStatusRailKey.self] }
        set { self[InStatusRailKey.self] = newValue }
    }
}

/// What a round library button shows: its own colored circle in the top row, only the symbol in the side
/// strip, where the system button draws the circle.
private struct ControlFace: View {
    @Environment(\.inStatusRail) private var inStatusRail
    let systemName: String
    let size: CGFloat
    let scale: CGFloat
    let fill: Color

    var body: some View {
        if inStatusRail {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 29, height: 29)
        } else {
            Image(systemName: systemName)
                .font(.system(size: size * scale, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(fill, in: Circle())
        }
    }
}

private struct ControlButtonStyle: ViewModifier {
    @Environment(\.inStatusRail) private var inStatusRail
    let tint: Color?

    func body(content: Content) -> some View {
        if inStatusRail, #available(iOS 26.0, *) {
            Group {
                if let tint {
                    content.buttonStyle(.glassProminent).tint(tint)
                } else {
                    content.buttonStyle(.glass)
                }
            }
            .buttonBorderShape(.circle)
            .controlSize(.regular)
        } else {
            content.buttonStyle(.plain)
        }
    }
}

/// Touch-and-hold choices for a saved drawing, in My Art and in a page's gallery.
struct ArtworkMenu: View {
    let artwork: Artwork
    let artworkStore: ArtworkStore
    let onDelete: () -> Void
    /// Offered for finished drawings: play it as a jigsaw.
    var onPuzzle: (() -> Void)? = nil
    /// Offered when Talking Pictures is on: record a few words about it.
    var onVoiceNote: (() -> Void)? = nil

    @Environment(\.supportsMultipleWindows) private var supportsMultipleWindows
    @Environment(\.openWindow) private var openWindow
    @State private var openDrawings = OpenDrawings.shared

    var body: some View {
        // iPad: keep coloring this drawing in a window of its own, beside this one.
        if supportsMultipleWindows && !openDrawings.ids.contains(artwork.id) {
            Button {
                openWindow(value: OpenDrawings.windowValue(for: artwork))
            } label: {
                Label("Open in New Window", systemImage: "plus.rectangle.on.rectangle")
            }
        }

        Button {
            withAnimation(.spring(duration: 0.3)) {
                _ = artworkStore.duplicate(artwork)
            }
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        } label: {
            Label("Make a Copy", systemImage: "plus.square.on.square")
        }

        if let onPuzzle {
            Button(action: onPuzzle) {
                Label("Make a puzzle", systemImage: "puzzlepiece.fill")
            }
        }

        if let onVoiceNote {
            Button(action: onVoiceNote) {
                Label("Tell us about your picture!", systemImage: "mic.fill")
            }
        }

        Button(role: .destructive, action: onDelete) {
            Label("Delete", systemImage: "trash")
        }
    }
}
