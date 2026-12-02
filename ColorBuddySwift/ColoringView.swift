import Photos
import SwiftUI

struct ColoringView: View {
    let drawingID: UUID
    let page: ColoringPage
    let initialArtworkState: String?
    let onArtworkStateChanged: (String) -> Void
    let onPreviewChanged: (UIImage) -> Void
    /// The picture was saved to Photos with Done.
    let onFinished: () -> Void
    /// How much of the page has a fill, from 0 to 1, for the library's progress ring.
    var onProgressChanged: (Double) -> Void = { _ in }
    let onBack: () -> Void

    @State private var selectedColor = Color.paletteBlue
    @State private var effect = PaintEffect.plain
    /// The last color picked with "More colors", shown inside its rainbow ring.
    @State private var customColor = Color(red: 0.93, green: 0.42, blue: 0.62)
    /// The last stamp and brush an artist picked are kept, so the next picture starts with them.
    @AppStorage("ColorBuddySwift.lastStamp") private var stamp = StampShape.star
    @AppStorage("ColorBuddySwift.lastBrush") private var brushStyle = BrushStyle.marker
    @State private var tool: ColoringTool = .bucket
    @State private var brushSize: CGFloat = 22
    /// A sticker earned while coloring (not by finishing), shown for a few seconds at the top.
    @State private var stickerToast: Sticker?
    @Environment(\.accessibilityReduceMotion) private var reduceMotionForToast
    /// Each tool keeps its own size, so erasing broadly never changes a fine drawing brush.
    @AppStorage("ColorBuddySwift.lastBrushSize") private var storedBrushSize = 22.0
    @AppStorage("ColorBuddySwift.lastEraserSize") private var storedEraserSize = 30.0
    @AppStorage("ColorBuddySwift.lastStampSize") private var storedStampSize = 22.0
    @State private var command = SVGColoringCommand.none
    @State private var commandCounter = 0
    @State private var canvasReady = false
    @State private var showingPalette = false
    @State private var showingBrushSize = false
    /// True from tapping Done until the save finishes, so a double tap doesn't save the picture twice.
    @State private var isSaving = false
    @State private var isLeaving = false
    @State private var showingCelebration = false
    /// A short confetti burst when every part of the picture has been filled.
    @State private var showingPageComplete = false
    /// Whether anything is colored yet; a blank page isn't worth saving to Photos.
    @State private var hasArt = false
    @State private var showingPhotoError = false
    @State private var photoErrorMessage = ""
    @State private var showingResetConfirmation = false
    @State private var canUndo = false
    @State private var canRedo = false
    @State private var lastPaintTool: ColoringTool = .bucket
    /// The tool before the current one, for the Pencil's "switch to previous tool" setting.
    @State private var previousTool: ColoringTool = .brush
    @State private var isZoomed = false
    @State private var isReplaying = false
    /// Tappable parts of the page with no fill yet, and how many there are in all.
    @State private var partsLeft = 0
    @State private var partCount = 0
    @AppStorage(PencilSettings.pencilOnlyKey) private var pencilOnly = false
    @AppStorage(PencilSettings.doubleTapUndoKey) private var pencilDoubleTapUndoes = false
    @AppStorage(ToolbarMetrics.biggerKey) private var biggerButtons = false
    /// Landscape: paint tools on the left edge, for left-handed artists.
    @AppStorage(ToolbarMetrics.leftHandedKey) private var leftHanded = false
    @AppStorage(MagicColors.enabledKey) private var magicColorsOn = true
    @AppStorage(SoundEffects.enabledKey) private var soundsOn = false
    @State private var magicCasts = 0
    @State private var showingMixer = false
    @State private var showingCatcher = false
    @State private var together = ColorTogether.shared
    @AppStorage(ColorTogether.enabledKey) private var togetherOn = false
    @AppStorage(ColorCatcher.enabledKey) private var colorCatcherOn = false
    /// The outlines' color, as the page reports it.
    @State private var lineColor = "#111111"
    /// The picture just saved to Photos, for the celebration card.
    @State private var celebrationPicture: UIImage?
    /// The library's Favorites, newest first, as comma-separated page names.
    @AppStorage(ArtworkStore.favoritesKey) private var favoritesRaw = ""
    @State private var favoriteTaps = 0
    /// Color by number: parts show which palette color they ask for. Remembered for the next picture.
    @AppStorage(MagicColors.colorByNumberKey) private var showNumbers = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.isOnBreak) private var isOnBreak
    /// Brush strokes and stamps are copied across the middle of the page, like butterfly wings.
    @State private var mirror = false
    /// How mirror copies strokes: side to side, into four corners, or six times around like a snowflake.
    @State private var mirrorStyle = MirrorStyle.sides
    /// Colors picked with "More colors", newest first, as comma-separated "#RRGGBB".
    @AppStorage("ColorBuddySwift.recentColors") private var recentColorsRaw = ""
    /// The palette color whose lighter and darker shades are showing, after touching and holding it.
    @State private var shadeSourceName: String?

    private static let recentColorLimit = 5

    // Fixed RGB values only: system colors like .cyan shift in Dark Mode, which would change what gets painted.
    /// The palette, shared with the grown-ups area (its favorite-color stat names colors from it).
    static let palette: [PaletteColor] = [
        PaletteColor("Blue", .paletteBlue),
        PaletteColor("Pink", .palettePink),
        PaletteColor("Purple", .palettePurple),
        PaletteColor("Yellow", .paletteYellow),
        PaletteColor("Green", .paletteGreen),
        PaletteColor("Orange", .paletteOrange),
        PaletteColor("Red", .paletteRed),
        PaletteColor("Brown", .paletteBrown),
        PaletteColor("Sky Blue", Color(red: 0.45, green: 0.78, blue: 0.98)),
        PaletteColor("Mint", Color(red: 0.55, green: 0.88, blue: 0.72)),
        PaletteColor("Indigo", Color(red: 0.30, green: 0.26, blue: 0.72)),
        PaletteColor("Teal", Color(red: 0.08, green: 0.58, blue: 0.62)),
        PaletteColor("Black", .black),
        PaletteColor("Gray", Color(red: 0.58, green: 0.58, blue: 0.60)),
        PaletteColor("Peach", Color(red: 0.98, green: 0.74, blue: 0.48)),
        PaletteColor("Cream", Color(red: 0.98, green: 0.88, blue: 0.67)),
        PaletteColor("Crimson", Color(red: 0.62, green: 0.05, blue: 0.22)),
        PaletteColor("Lime", Color(red: 0.68, green: 0.87, blue: 0.22)),
        PaletteColor("Lavender", Color(red: 0.78, green: 0.66, blue: 0.97)),
        PaletteColor("Dark Green", Color(red: 0.11, green: 0.44, blue: 0.24))
    ]

    private var palette: [PaletteColor] { Self.palette }
    /// The daily challenge's color, marked in the palette.
    private var todaysColorName: String { DailyColor.swatch().name }

    private var isInteractionBlocked: Bool {
        isSaving || isLeaving || showingCelebration || showingResetConfirmation || showingPhotoError || showingMixer || showingCatcher
            || isOnBreak || scenePhase != .active
    }

    private var canUseDrawingControls: Bool { canvasReady && !isInteractionBlocked }

    var body: some View {
        GeometryReader { proxy in
            let metrics = ToolbarMetrics(size: proxy.size, bigger: biggerButtons)

            ZStack {
                // Night-sky blue in the evening, like the library.
                Evening.backdrop.ignoresSafeArea()

                // Keep the web canvas at one structural position. Moving it between conditional
                // stacks recreates its coordinator on rotation and can reload the original drawing.
                coloringStage
                    .padding(.top, metrics.isPortrait ? metrics.barHeight : 0)
                    .padding(.bottom, metrics.isPortrait ? metrics.barHeight : 0)
                    .padding(.leading, metrics.isPortrait ? 0 : (leftHanded ? metrics.paintSideWidth : metrics.sideWidth))
                    .padding(.trailing, metrics.isPortrait ? 0 : (leftHanded ? metrics.sideWidth : metrics.paintSideWidth))

                if metrics.isPortrait {
                    VStack(spacing: 0) {
                        pageControls(metrics)
                            .padding(.horizontal, 16)
                            .frame(height: metrics.barHeight)

                        Spacer(minLength: 0)
                            .allowsHitTesting(false)

                        paintControls(metrics)
                            .frame(height: metrics.barHeight)
                    }
                } else {
                    let pageSide = pageControls(metrics)
                        .padding(.vertical, metrics.compact ? 12 : 26)
                        .frame(width: metrics.sideWidth)
                    // The paint tools' rounded edge faces the picture, whichever side they're on.
                    let paintSide = paintControls(metrics)
                        .padding(.vertical, metrics.compact ? 12 : 28)
                        .frame(width: metrics.paintSideWidth)
                        .frame(maxHeight: .infinity)
                        .background(
                            UnevenRoundedRectangle(
                                topLeadingRadius: leftHanded ? 0 : 34,
                                bottomLeadingRadius: leftHanded ? 0 : 34,
                                bottomTrailingRadius: leftHanded ? 34 : 0,
                                topTrailingRadius: leftHanded ? 34 : 0,
                                style: .continuous
                            )
                            .fill(Evening.backdrop)
                            .ignoresSafeArea()
                        )
                    HStack(spacing: 0) {
                        if leftHanded {
                            paintSide
                            Spacer(minLength: 0)
                                .allowsHitTesting(false)
                            pageSide
                        } else {
                            pageSide
                            Spacer(minLength: 0)
                                .allowsHitTesting(false)
                            paintSide
                        }
                    }
                }

                if showingPalette {
                    paletteOverlay(metrics, in: proxy.size)
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }

                if showingBrushSize {
                    brushSizeOverlay(metrics)
                        .transition(.opacity.combined(with: .move(edge: metrics.isPortrait ? .bottom : (leftHanded ? .leading : .trailing))))
                }

                if showingPageComplete {
                    PageCompleteBurst()
                        .transition(.opacity)
                }

                if showingCelebration {
                    CelebrationView(picture: celebrationPicture, onFinish: goBack)
                        .transition(.opacity)
                }
            }
        }
        // Saving the drawing before leaving can take a moment. The screen answers the tap at once by
        // settling back and dimming, so Home never feels like it did nothing.
        .scaleEffect(isLeaving && !reduceMotionForToast ? 0.95 : 1)
        .opacity(isLeaving ? 0.75 : 1)
        .animation(.smooth(duration: 0.3), value: isLeaving)
        .background(Evening.backdrop.ignoresSafeArea())
        .background { keyboardOnlyShortcuts }
        .focusedSceneValue(\.coloringMenuActions, menuActions)
        // Edge swipes stay with the drawing; an artist coloring near the bezel shouldn't open Control Center or leave the app.
        .defersSystemGestures(on: .all)
        .statusBarHidden()
        .overlay(alignment: .top) { stickerToastView }
        // The optional background tune plays only while this screen is up and the app is in front.
        .onAppear {
            SoundEffects.shared.setMusicPlaying(true)
            // A remembered stamp that the sticker book no longer unlocks (after a reset) goes back to the star.
            if !StampShape.available.contains(stamp) { stamp = .star }
            brushSize = rememberedSize(for: tool)
            // For those who can't read yet: the picture says what it is.
            ColorSpeaker.shared.say(page.title)
        }
        .onDisappear { SoundEffects.shared.setMusicPlaying(false) }
        .onChange(of: brushSize) { _, size in rememberSize(size, for: tool) }
        // Shaking the device rolls the surprise-color die.
        .onReceive(NotificationCenter.default.publisher(for: .deviceDidShake)) { _ in
            guard canUseDrawingControls, !isReplaying, effect != .rainbow else { return }
            pickSurpriseColor()
        }
        .onChange(of: scenePhase) { _, phase in
            SoundEffects.shared.setMusicPlaying(phase == .active)
        }
        .onChange(of: showingPalette) { _, isShowing in
            // A custom color is remembered once the artist is done choosing it, not on every move of the picker.
            if !isShowing && selectedColor == customColor {
                rememberRecentColor(customColor)
            }
        }
        .onChange(of: tool) { oldTool, newTool in
            rememberSize(brushSize, for: oldTool)
            brushSize = rememberedSize(for: newTool)
            previousTool = oldTool
            if newTool != .eraser {
                lastPaintTool = newTool
            }
        }
        .sheet(isPresented: $showingMixer) {
            ColorMixerView(paints: mixingPaints) { color in
                showingMixer = false
                StickerBook.shared.recordMix()
                // The library isn't on screen to greet it, so say so right here.
                if StickerBook.shared.justEarned().contains(.colorMixer) {
                    let message = String(localized: "New sticker!") + " " + Sticker.colorMixer.title
                    UIAccessibility.post(notification: .announcement, argument: message)
                    ColorSpeaker.shared.say(message)
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                    showStickerToast(.colorMixer)
                }
                rememberRecentColor(color)
                pickColor(color)
            } onClose: {
                showingMixer = false
            }
            .presentationDetents([.large])
            .presentationBackground(Evening.backdrop)
        }
        // Color Together: what the other device colored, and what this one had before the session began.
        .onChange(of: together.remoteRevision) { applyRemoteFills() }
        // A joined session gets its drawing just after this screen opens.
        .onChange(of: together.drawingID) { applyRemoteFills() }
        .onAppear { together.opened(drawingID, state: initialArtworkState) }
        .fullScreenCover(isPresented: $showingCatcher) {
            // The catcher already said the color's name.
            ColorCatcherView { color, _ in
                showingCatcher = false
                rememberRecentColor(color)
                pickColor(color)
            } onClose: {
                showingCatcher = false
            }
        }
        // The break screen covers the app; the mixing bowl and camera shouldn't sit on top of it.
        .onChange(of: isOnBreak) { _, onBreak in
            if onBreak {
                showingMixer = false
                showingCatcher = false
            }
        }
        .alert("Start over?", isPresented: $showingResetConfirmation) {
            Button("Start Over", role: .destructive, action: resetPage)
            Button("Keep Coloring", role: .cancel) { }
        } message: {
            Text("This clears the whole picture. Undo can bring it back.")
        }
        .alert("Could not save yet", isPresented: $showingPhotoError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(photoErrorMessage)
        }
    }

    private var coloringStage: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.white)
                .padding(.vertical, 18)
                .padding(.horizontal, 8)

            SVGColoringCanvas(
                page: page,
                paint: effect.paint(with: selectedColor.hexString),
                stamp: stamp,
                brushStyle: brushStyle,
                pencilOnly: pencilOnly,
                mirror: mirror,
                mirrorStyle: mirrorStyle,
                showNumbers: showNumbers,
                letterText: PictureSignature.name,
                inputBlocked: isInteractionBlocked,
                controlsOpen: showingPalette || showingBrushSize,
                tool: tool,
                brushSize: brushSize,
                command: command,
                initialArtworkState: initialArtworkState,
                onReadyStateChanged: { isReady in
                    canvasReady = isReady
                    if isReady {
                        together.canvasLoaded(drawingID)
                        applyRemoteFills()
                    }
                    // A page reload drops any save in progress; let the artist try again.
                    if !isReady {
                        isSaving = false
                    }
                },
                onSnapshot: saveSnapshot,
                onRemoteFillsApplied: { json in together.confirmFills(json, drawing: drawingID) },
                onArtworkStateChanged: { state in
                    onArtworkStateChanged(state)
                    together.noteState(state, drawing: drawingID)
                    // Anything the canvas never confirmed is offered again.
                    applyRemoteFills()
                },
                onHistoryChanged: { undoAvailable, redoAvailable, artAvailable in
                    canUndo = undoAvailable
                    canRedo = redoAvailable
                    hasArt = artAvailable
                },
                onInteraction: dismissOverlays,
                onPreview: onPreviewChanged,
                onClose: onBack,
                onZoomChanged: { zoomed in
                    let wasZoomed = isZoomed
                    withAnimation(.spring(duration: 0.25)) { isZoomed = zoomed }
                    // Each time the picture goes from whole to zoomed in counts once.
                    if zoomed && !wasZoomed {
                        StickerBook.shared.recordZoom()
                        if StickerBook.shared.justEarned().contains(.closeLook) {
                            UINotificationFeedbackGenerator().notificationOccurred(.success)
                            showStickerToast(.closeLook)
                        }
                    }
                },
                onReplayChanged: { playing in
                    withAnimation(.spring(duration: 0.25)) { isReplaying = playing }
                },
                onPageComplete: celebratePageComplete,
                onFingerTap: { redo in
                    if redo {
                        if canRedo { self.redo() }
                    } else if canUndo {
                        undo()
                    }
                },
                onPencilDoubleTap: { action in
                    // A grown-up can make double-tap undo, which the iPad's own Pencil setting doesn't offer.
                    if pencilDoubleTapUndoes {
                        if canUndo { undo() }
                    } else {
                        handlePencilAction(action)
                    }
                },
                onPencilSqueeze: handlePencilAction,
                onColorPicked: pickUpColor,
                onPartsLeftChanged: { left, total in
                    withAnimation(.spring(duration: 0.3)) {
                        partsLeft = left
                        partCount = total
                    }
                    // Pages with only a part or two (the blank page) have no progress worth showing.
                    if total >= 3 {
                        onProgressChanged(Double(total - left) / Double(total))
                    }
                },
                onLineColorChanged: { lineColor = $0 == "rainbow" ? $0 : $0.uppercased() }
            )
            // The canvas fills the card so zoomed-in art reaches its rounded edges; the page keeps its margin inside.
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(.vertical, 18)
            .padding(.horizontal, 8)
            .opacity(canvasReady ? 1 : 0.35)

            if !canvasReady {
                ProgressView()
                    .controlSize(.large)
                    .tint(.appLavender)
            }
        }
        // iPad: the picture's name across the top; a tap reads it out for those who can't read yet.
        // Only shown when sounds are on (they're off on a fresh install).
        .overlay(alignment: .top) {
            if soundsOn && horizontalSizeClass == .regular && verticalSizeClass == .regular && canvasReady && !isZoomed && !isReplaying {
                Button {
                    ColorSpeaker.shared.say(page.title, whenAsked: true)
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Label(page.title, systemImage: "speaker.wave.2.fill")
                        .font(.system(.title3, design: .rounded).weight(.heavy))
                        .foregroundStyle(Color.appLavender)
                        .lineLimit(1)
                        .padding(.horizontal, 18)
                        .frame(height: 44)
                        .background(.white.opacity(0.92), in: Capsule())
                        .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
                }
                .buttonStyle(.plain)
                .roundHover()
                .padding(.top, 36)
                .frame(maxWidth: 320)
                .accessibilityLabel(page.title)
                .accessibilityHint("Says the picture's name")
                .transition(.opacity)
            }
        }
        .overlay(alignment: .topTrailing) {
            if isZoomed {
                zoomOutButton
                    .padding(.top, 32)
                    .padding(.trailing, 22)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .overlay(alignment: .topLeading) {
            if canvasReady && !isZoomed {
                HStack(spacing: 12) {
                    if hasArt || isReplaying {
                        replayButton
                            .transition(.scale.combined(with: .opacity))
                    }
                    if !isReplaying {
                        favoriteButton
                            .transition(.scale.combined(with: .opacity))
                    }
                    if showsTogetherButton {
                        togetherButton
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(.top, 32)
                .padding(.leading, 22)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            VStack(spacing: 14) {
                if showsMagicButton {
                    magicButton
                        .transition(.scale.combined(with: .opacity))
                }
                if showsMissingButton {
                    missingButton
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.bottom, 32)
            .padding(.trailing, 22)
        }
        .disabled(!canUseDrawingControls)
    }

    /// While parts are still white, for pictures with enough of them; grown-ups can hide it.
    private var showsMagicButton: Bool {
        magicColorsOn && canvasReady && !isReplaying && partCount >= 3 && partsLeft > 0
    }

    /// Magic colors: every part still white gets a color, one after another. Undo takes it all back.
    private var magicButton: some View {
        Button(action: castMagic) {
            Image(systemName: "wand.and.rays")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(
                    AngularGradient(colors: [.palettePink, .palettePurple, .paletteBlue, .paletteGreen, .paletteYellow, .palettePink], center: .center),
                    in: Circle()
                )
                .overlay(Circle().stroke(.white, lineWidth: 3))
                .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
                .symbolEffect(.bounce, value: magicCasts)
        }
        .buttonStyle(.plain)
        .roundHover()
        .help(Text("Magic colors"))
        .accessibilityLabel(Text("Magic colors"))
        .accessibilityHint(Text("Colors every part that's still white. Undo takes it back."))
    }

    private func castMagic() {
        guard showsMagicButton else { return }
        dismissOverlays()
        magicCasts += 1
        commandCounter += 1
        command = .magicFill(commandCounter)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        StickerBook.shared.recordMagic()
        if StickerBook.shared.justEarned().contains(.magicMaker) {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            showStickerToast(.magicMaker)
        }
    }

    /// Only once the picture is nearly done: the last few blank parts are the easy ones to miss.
    private var showsMissingButton: Bool {
        canvasReady && !isReplaying && hasArt && partCount >= 3 && partsLeft > 0 && partsLeft <= max(2, partCount / 4)
    }

    /// "What's left?": the parts still to fill blink, so a missed speck doesn't hold up the confetti.
    private var missingButton: some View {
        Button {
            dismissOverlays()
            commandCounter += 1
            command = .showMissing(commandCounter)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(Color(red: 1.0, green: 0.69, blue: 0.13), in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 3))
                .overlay(alignment: .topTrailing) {
                    Text(partsLeft, format: .number)
                        .font(.system(size: 13, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(minWidth: 22, minHeight: 22)
                        .background(Color.palettePink, in: Capsule())
                        .overlay(Capsule().stroke(.white, lineWidth: 2))
                        .offset(x: 6, y: -6)
                        .contentTransition(.numericText())
                }
                .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
                .symbolEffect(.bounce, value: partsLeft)
        }
        .buttonStyle(.plain)
        .roundHover()
        .keyboardShortcut(.onlyWithoutMenuBar("f", modifiers: .command))
        .help(Text("Show what's left to color"))
        .accessibilityLabel(Text("Show what's left to color"))
        .accessibilityValue(Text(partsLeft, format: .number))
    }

    /// What the Coloring menu (the iPad menu bar, or holding ⌘) can do right now. Nothing while
    /// the picture is loading or a celebration or question covers it.
    private var menuActions: ColoringMenuActions {
        let ready = canUseDrawingControls
        return ColoringMenuActions(
            done: ready && hasArt && !isSaving ? finishArtwork : nil,
            showMissing: ready && showsMissingButton ? {
                dismissOverlays()
                commandCounter += 1
                command = .showMissing(commandCounter)
            } : nil,
            magicColors: ready && showsMagicButton ? castMagic : nil,
            zoomIn: ready ? {
                commandCounter += 1
                command = .zoomIn(commandCounter)
            } : nil,
            zoomOut: ready && isZoomed ? {
                commandCounter += 1
                command = .zoomOutStep(commandCounter)
            } : nil,
            wholePicture: ready && isZoomed ? {
                commandCounter += 1
                command = .zoomOut(commandCounter)
            } : nil
        )
    }

    /// Hardware keyboard commands (an iPad with a keyboard) that have no button of their own.
    /// Holding Command lists them, with the shortcuts on the toolbar buttons.
    private var keyboardOnlyShortcuts: some View {
        Group {
            Button("Smaller Brush") { changeBrushSize(by: -4) }
                .keyboardShortcut("[", modifiers: [])
            Button("Bigger Brush") { changeBrushSize(by: 4) }
                .keyboardShortcut("]", modifiers: [])
            // Zooming lives in the Coloring menu on iPad; an iPhone with a keyboard gets it here.
            Button("See the whole picture") { menuActions.wholePicture?() }
                .keyboardShortcut(.onlyWithoutMenuBar("0", modifiers: .command))
            Button("Zoom In") { menuActions.zoomIn?() }
                .keyboardShortcut(.onlyWithoutMenuBar("=", modifiers: .command))
            Button("Zoom Out") { menuActions.zoomOut?() }
                .keyboardShortcut(.onlyWithoutMenuBar("-", modifiers: .command))
            Button("Mirror") { stepMirror() }
                .keyboardShortcut("m", modifiers: [])
            Button("Previous Choice") { stepOption(by: -1) }
                .keyboardShortcut(",", modifiers: [])
            Button("Next Choice") { stepOption(by: 1) }
                .keyboardShortcut(".", modifiers: [])
            Button("Surprise color") { pickSurpriseColor() }
                .keyboardShortcut("r", modifiers: [])
            // 1 to 9, then 0, pick the first ten palette colors.
            ForEach(Array(palette.prefix(10).enumerated()), id: \.offset) { index, swatch in
                Button(swatch.name) { pickColor(swatch.color, name: swatch.name) }
                    .keyboardShortcut(KeyEquivalent(Character(String((index + 1) % 10))), modifiers: [])
            }
            Button("Close") { dismissOverlays() }
                .keyboardShortcut(.escape, modifiers: [])
        }
        .opacity(0)
        .frame(width: 0, height: 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .disabled(!canUseDrawingControls)
    }

    private func celebratePageComplete() {
        withAnimation(.easeOut(duration: 0.2)) { showingPageComplete = true }
        SoundEffects.shared.playCelebration()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        UIAccessibility.post(notification: .announcement, argument: String(localized: "You colored it all!"))
        Task {
            try? await Task.sleep(for: .seconds(2.6))
            withAnimation(.easeOut(duration: 0.4)) { showingPageComplete = false }
        }
    }

    @State private var surpriseColorRolls = 0

    /// A die that picks a random palette color (never the one already chosen) and says its name.
    private func pickSurpriseColor() {
        let choices = palette.filter { $0.color != selectedColor || effect == .rainbow }
        guard let swatch = choices.randomElement() else { return }
        surpriseColorRolls += 1
        pickColor(swatch.color, name: swatch.name)
    }

    /// The keyboard's , and . step through what the current tool can change: stamps, brush styles,
    /// or (for the bucket and eraser) the paint effects.
    private func stepOption(by step: Int) {
        func next<T: Equatable>(_ all: [T], after current: T) -> T {
            let index = all.firstIndex(of: current) ?? 0
            return all[(index + step + all.count) % all.count]
        }
        switch tool {
        case .stamp:
            stamp = next(StampShape.available, after: stamp)
            ColorSpeaker.shared.say(stamp.title)
        case .brush:
            brushStyle = next(BrushStyle.allCases, after: brushStyle)
            ColorSpeaker.shared.say(brushStyle.title)
        case .bucket, .eraser:
            effect = next(PaintEffect.allCases, after: effect)
            ColorSpeaker.shared.say(effect.title)
            if tool == .eraser { tool = lastPaintTool }
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func showStickerToast(_ sticker: Sticker) {
        // The same happy chime as the "Great job!" card (it follows the sound switch).
        SoundEffects.shared.play(.celebration)
        withAnimation(reduceMotionForToast ? .easeInOut(duration: 0.2) : .spring(duration: 0.4)) { stickerToast = sticker }
        Task {
            try? await Task.sleep(for: .seconds(3.5))
            if stickerToast == sticker {
                withAnimation(.easeInOut(duration: 0.3)) { stickerToast = nil }
            }
        }
    }

    @ViewBuilder
    private var stickerToastView: some View {
        if let sticker = stickerToast {
            HStack(spacing: 10) {
                Image(systemName: sticker.symbolName)
                    .font(.system(size: 22, weight: .bold))
                Text("New sticker!")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                Text(sticker.title)
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(sticker.color, in: Capsule())
            .overlay(Capsule().stroke(.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.25), radius: 6, y: 3)
            .padding(.top, 12)
            .transition(reduceMotionForToast ? .opacity : .move(edge: .top).combined(with: .opacity))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    /// The outline colors, in a row: black first (each page's own lines), then softer ones.
    static let lineColors: [(hex: String, name: String.LocalizationValue)] = [
        ("#111111", "Black"), ("#6B3E1F", "Brown"), ("#1F3A8A", "Navy"), ("#6D28D9", "Purple"), ("#DB2777", "Pink"),
        ("#0F766E", "Teal"), ("#B91C1C", "Red"), ("rainbow", "Rainbow"),
    ]

    /// Every outline color is always in view: the label, then the icon, make way on a small screen,
    /// and the colors share whatever width is left.
    private func lineColorRow(size: CGFloat) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: size * 0.22) {
                lineColorIcon(size: size)
                Text("Lines")
                    .font(.system(size: size * 0.36, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.appLavender)
                    .lineLimit(1)
                    .fixedSize()
                lineColorChoices(size: size)
            }
            HStack(spacing: size * 0.16) {
                lineColorIcon(size: size)
                lineColorChoices(size: size)
            }
            lineColorChoices(size: size)
        }
        .padding(.leading, size * 0.35)
        .padding(.trailing, size * 0.2)
        .frame(height: size)
        .background(.white, in: Capsule())
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Lines")
    }

    private func lineColorIcon(size: CGFloat) -> some View {
        Image(systemName: "scribble.variable")
            .font(.system(size: size * 0.45, weight: .bold))
            .foregroundStyle(Color.appLavender)
            .accessibilityHidden(true)
    }

    private func lineColorChoices(size: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(Self.lineColors, id: \.hex) { choice in
                let isSelected = lineColor == choice.hex
                Button {
                    commandCounter += 1
                    command = .lineColor(commandCounter, choice.hex)
                    ColorSpeaker.shared.say(String(localized: choice.name))
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Circle()
                        .strokeBorder(
                            choice.hex == "rainbow"
                                ? AnyShapeStyle(AngularGradient(colors: PaintEffect.rainbowColors + [PaintEffect.rainbowColors[0]], center: .center))
                                : AnyShapeStyle(Color(hex: choice.hex) ?? .black),
                            lineWidth: size * 0.15
                        )
                        .padding(size * 0.11)
                        // The selection ring is drawn inside the color's own space, so nothing can cut it off.
                        .overlay(Circle().strokeBorder(isSelected ? Color.appLavender : .clear, lineWidth: size * 0.06))
                        .frame(maxWidth: size * 0.86, maxHeight: size * 0.86)
                        // An equal share of the row, all of it tappable.
                        .frame(minWidth: 0, idealWidth: size * 0.86, maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(String(localized: choice.name)))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }

    /// Small, medium and large in one tap, for hands not ready for the slider.
    private var sizePresetValues: [(size: CGFloat, name: String.LocalizationValue)] {
        [(tool == .stamp ? 12 : 6, "Small"), (22, "Medium"), (38, "Large")]
    }

    private func sizePresets(axis: Axis) -> some View {
        let layout = axis == .horizontal ? AnyLayout(HStackLayout(spacing: 14)) : AnyLayout(VStackLayout(spacing: 14))
        return layout {
            ForEach(sizePresetValues, id: \.size) { preset in
                Button {
                    withAnimation(.spring(duration: 0.25)) { brushSize = preset.size }
                    ColorSpeaker.shared.say(String(localized: preset.name))
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    Circle()
                        .fill(tool == .eraser ? Color.gray.opacity(0.5) : selectedColor)
                        .frame(width: 8 + preset.size * 0.6, height: 8 + preset.size * 0.6)
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(abs(brushSize - preset.size) < 2 ? 0.95 : 0.5), in: Circle())
                        .overlay(Circle().stroke(abs(brushSize - preset.size) < 2 ? Color.softOrange : .clear, lineWidth: 3))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(String(localized: preset.name)))
                .accessibilityAddTraits(abs(brushSize - preset.size) < 2 ? .isSelected : [])
            }
        }
    }

    /// Turns color by number on and off.
    private func numbersSwitch(height: CGFloat) -> some View {
        Button {
            withAnimation(.spring(duration: 0.3)) { showNumbers.toggle() }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "number")
                    .font(.system(size: height * 0.4, weight: .heavy))
                Text("Color by number")
                    .font(.system(size: height * 0.34, weight: .bold, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 4)
                Image(systemName: showNumbers ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: height * 0.42, weight: .bold))
            }
            .foregroundStyle(showNumbers ? .white : Color.appLavender)
            .padding(.horizontal, height * 0.35)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(showNumbers ? Color.appLavender : .white, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Color by number")
        .accessibilityAddTraits(showNumbers ? .isSelected : [])
    }

    /// Puts the palette away without choosing anything. (Escape does the same, from `keyboardOnlyShortcuts`.)
    private func closePaletteButton(size: CGFloat) -> some View {
        Button {
            dismissOverlays()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: size * 0.4, weight: .heavy))
                .foregroundStyle(Color.appLavender)
                .frame(width: size, height: size)
                .background(.white, in: Circle())
                // Small screens shrink the circle; the finger target stays at least 44 points.
                .contentShape(Circle().inset(by: min(0, (size - 44) / 2)))
        }
        .buttonStyle(.plain)
        .roundHover()
        .help("Close")
        .accessibilityLabel("Close")
    }

    /// Opens the mixing bowl: two paints in, a new color out.
    private func mixerButton(size: CGFloat) -> some View {
        Button {
            showingMixer = true
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            ZStack {
                Circle().fill(.white)
                // Three overlapping drops, like paint running together.
                mixerDrop(.paletteYellow, size: size, x: 0, y: -0.13)
                mixerDrop(.paletteBlue, size: size, x: 0.11, y: 0.065)
                mixerDrop(.paletteRed, size: size, x: -0.11, y: 0.065)
            }
            .compositingGroup()
            .frame(width: size, height: size)
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.16), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        .roundHover()
        .help("Mix colors")
        .accessibilityLabel("Mix colors")
    }

    /// One drop on the mixing button; x and y are fractions of the button's size.
    private func mixerDrop(_ color: Color, size: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        Circle()
            .fill(color.opacity(0.85))
            .frame(width: size * 0.42, height: size * 0.42)
            .offset(x: size * x, y: size * y)
            .blendMode(.multiply)
    }

    /// Paints for the mixing bowl: the primaries first, then white and black for lighter and darker.
    private var mixingPaints: [ColorMixerView.Paint] {
        let names = ["Red", "Yellow", "Blue", "Green", "Pink", "Purple", "Orange", "Brown"]
        var paints = names.compactMap { name in
            palette.first { $0.name == String(localized: String.LocalizationValue(name)) }
                .map { ColorMixerView.Paint(name: $0.name, color: $0.color) }
        }
        paints.append(ColorMixerView.Paint(name: String(localized: "White"), color: .white))
        paints.append(ColorMixerView.Paint(name: String(localized: "Black"), color: .black))
        return paints
    }

    /// Color Catcher is on in the grown-ups area and there's a camera to use.
    private var showsCatcher: Bool {
        colorCatcherOn && ColorCatcher.hasCamera
    }

    private func catcherButton(size: CGFloat) -> some View {
        Button {
            showingPalette = false
            showingCatcher = true
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Image(systemName: "camera.fill")
                .font(.system(size: size * 0.4, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(Color.paletteBlue.gradient, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 2))
                .shadow(color: .black.opacity(0.16), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        .roundHover()
        .help("Catch a color")
        .accessibilityLabel("Catch a color with the camera")
    }

    private func surpriseColorButton(size: CGFloat) -> some View {
        Button(action: pickSurpriseColor) {
            Image(systemName: "dice.fill")
                .font(.system(size: size * 0.46, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(
                    AngularGradient(colors: PaintEffect.rainbowColors + [PaintEffect.rainbowColors[0]], center: .center),
                    in: Circle()
                )
                .overlay(Circle().stroke(.white, lineWidth: 2))
                .shadow(color: .black.opacity(0.16), radius: 4, y: 2)
                .symbolEffect(.bounce, value: surpriseColorRolls)
        }
        .buttonStyle(.plain)
        .roundHover()
        .help("Surprise color")
        .accessibilityLabel("Surprise color")
    }

    /// Picking a color from the palette or the keyboard.
    /// name is spoken for palette colors; recent custom colors have none worth saying.
    private func pickColor(_ color: Color, name: String? = nil) {
        if let name {
            ColorSpeaker.shared.say(name)
        }
        selectedColor = color
        // Rainbow ignores the color, so picking one means the artist wants that color now.
        if effect == .rainbow {
            effect = .plain
        }
        showingPalette = false
        showingBrushSize = false
        // Keep the current tool so picking a color never interrupts drawing; leave the eraser for the last paint tool.
        if tool == .eraser {
            tool = lastPaintTool
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    /// The color dropper: touching and holding a colored spot on the page picks up that paint,
    /// effect and all, keeping the current tool.
    private func pickUpColor(_ paint: String) {
        let parts = paint.split(separator: ":", maxSplits: 1).map(String.init)
        if paint == PaintEffect.rainbow.paint(with: "") {
            effect = .rainbow
            ColorSpeaker.shared.say(PaintEffect.rainbow.title)
        } else {
            let hex = parts.last ?? paint
            guard let color = Color(hex: hex) else { return }
            effect = parts.count == 2 ? PaintEffect(rawValue: parts[0]) ?? .plain : .plain
            if let match = palette.first(where: { $0.color.hexString == color.hexString }) {
                selectedColor = match.color
                ColorSpeaker.shared.say(match.name)
            } else {
                selectedColor = color
                rememberRecentColor(color)
            }
        }
        showingPalette = false
        showingBrushSize = false
        SoundEffects.shared.play(.note(SoundEffects.noteIndex(forPaint: paint)))
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func changeBrushSize(by step: CGFloat) {
        brushSize = min(46, max(tool == .stamp ? 8 : 2, brushSize + step))
    }

    private func rememberSize(_ size: CGFloat, for tool: ColoringTool) {
        switch tool {
        case .eraser: storedEraserSize = Double(size)
        case .stamp: storedStampSize = Double(size)
        case .brush, .bucket: storedBrushSize = Double(size)
        }
    }

    private func rememberedSize(for tool: ColoringTool) -> CGFloat {
        let size: Double
        switch tool {
        case .eraser: size = storedEraserSize
        case .stamp: size = storedStampSize
        case .brush, .bucket: size = storedBrushSize
        }
        return CGFloat(min(46, max(tool == .stamp ? 8 : 2, size)))
    }

    /// "Watch it again": replays the picture being colored. Tapping it (or the page) during a replay stops it.
    private var replayButton: some View {
        Button {
            dismissOverlays()
            commandCounter += 1
            command = isReplaying ? .stopReplay(commandCounter) : .replay(commandCounter)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Image(systemName: isReplaying ? "stop.fill" : "play.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(Color.softOrange, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 3))
                .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
        .roundHover()
        .help(isReplaying ? Text("Stop") : Text("Watch it again"))
        .accessibilityLabel(isReplaying ? Text("Stop") : Text("Watch it again"))
    }

    /// Shown when a grown-up turned Color Together on and there's a FaceTime call to share with.
    private var showsTogetherButton: Bool {
        togetherOn && (together.isEligible || together.isActive)
    }

    private var isColoringTogether: Bool {
        together.drawingID == drawingID
    }

    private var togetherButton: some View {
        Button {
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            if isColoringTogether {
                together.leave()
            } else {
                together.start(page, drawing: drawingID)
            }
        } label: {
            Image(systemName: "shareplay")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(isColoringTogether ? .white : Color.paletteGreen)
                .frame(width: 52, height: 52)
                .background(isColoringTogether ? Color.paletteGreen : .white, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 3))
                .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
                .overlay(alignment: .topTrailing) {
                    if isColoringTogether && together.participantCount > 1 {
                        Text("\(together.participantCount)")
                            .font(.system(size: 13, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(minWidth: 22, minHeight: 22)
                            .background(Color.palettePurple, in: Circle())
                            .overlay(Circle().stroke(.white, lineWidth: 2))
                            .offset(x: 4, y: -4)
                    }
                }
                .symbolEffect(.pulse, isActive: isColoringTogether && together.participantCount < 2)
        }
        .buttonStyle(.plain)
        .roundHover()
        .help(isColoringTogether ? Text("Stop coloring together") : Text("Color Together"))
        .accessibilityLabel(isColoringTogether ? Text("Stop coloring together") : Text("Color Together"))
        .accessibilityValue(isColoringTogether ? Text("\(together.participantCount) people") : Text(verbatim: ""))
    }

    /// Puts fills from the other device on the canvas, once it's ready for them.
    private func applyRemoteFills() {
        guard canvasReady, let json = together.pendingFills(for: drawingID) else { return }
        commandCounter += 1
        command = .remoteFills(commandCounter, json)
    }

    private var isFavorite: Bool {
        favoritesRaw.split(separator: ",").contains { $0 == page.rawValue }
    }

    /// A heart that adds this picture to the library's Favorites, or takes it out.
    private var favoriteButton: some View {
        Button {
            var list = favoritesRaw.split(separator: ",").map(String.init).filter { $0 != page.rawValue }
            let adding = !isFavorite
            if adding {
                list.insert(page.rawValue, at: 0)
                favoriteTaps += 1
                SoundEffects.shared.play(.stamp)
            }
            withAnimation(.spring(duration: 0.3)) {
                favoritesRaw = list.joined(separator: ",")
            }
            UIImpactFeedbackGenerator(style: adding ? .medium : .light).impactOccurred()
        } label: {
            Image(systemName: isFavorite ? "heart.fill" : "heart")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(isFavorite ? .white : Color.paletteRed)
                .frame(width: 52, height: 52)
                .background(isFavorite ? Color.paletteRed : .white, in: Circle())
                .overlay(Circle().stroke(isFavorite ? .white : Color.paletteRed.opacity(0.4), lineWidth: 3))
                .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
                .contentTransition(.symbolEffect(.replace))
                .symbolEffect(.bounce, value: favoriteTaps)
        }
        .buttonStyle(.plain)
        .roundHover()
        .help(isFavorite ? Text("Remove from Favorites") : Text("Add to Favorites"))
        .accessibilityLabel(isFavorite ? Text("Remove from Favorites") : Text("Add to Favorites"))
    }

    private var zoomOutButton: some View {
        Button {
            dismissOverlays()
            commandCounter += 1
            command = .zoomOut(commandCounter)
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Image(systemName: "arrow.down.right.and.arrow.up.left")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(Color.appLavender, in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 3))
                .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        .roundHover()
        .help("See the whole picture")
        .accessibilityLabel("See the whole picture")
    }

    /// Leaving, saving and history: a column on the left in landscape, a row along the top in portrait.
    private func pageControls(_ metrics: ToolbarMetrics) -> some View {
        let stack = metrics.isPortrait
            ? AnyLayout(HStackLayout(spacing: metrics.spacing))
            : AnyLayout(VStackLayout(spacing: metrics.spacing))

        return stack {
            toolbarButton(systemName: "house.fill", tint: .paletteBlue, label: "Back to pictures", metrics: metrics, requiresCanvas: false, action: goBack)
            toolbarButton(systemName: "checkmark", tint: .softOrange, label: "Done, save to Photos", metrics: metrics, isEnabled: hasArt && !isSaving, shortcut: .onlyWithoutMenuBar("s", modifiers: .command), action: finishArtwork)

            Spacer(minLength: metrics.spacing)

            toolbarButton(systemName: "trash.fill", tint: .softOrange, label: "Start over", metrics: metrics, action: confirmReset)
            toolbarButton(systemName: "arrow.uturn.backward", tint: .softOrange, label: "Undo", metrics: metrics, isEnabled: canUndo, shortcut: KeyboardShortcut("z", modifiers: .command), action: undo)
            toolbarButton(systemName: "arrow.uturn.forward", tint: .mutedGold, label: "Redo", metrics: metrics, isEnabled: canRedo, shortcut: KeyboardShortcut("z", modifiers: [.command, .shift]), action: redo)
        }
    }

    /// The paint tools and the current color: a column on the right in landscape, a row along the bottom in portrait.
    private func paintControls(_ metrics: ToolbarMetrics) -> some View {
        let stack = metrics.isPortrait
            ? AnyLayout(HStackLayout(spacing: metrics.spacing + 4))
            : AnyLayout(VStackLayout(spacing: metrics.spacing + 2))

        return stack {
            Spacer(minLength: 0)
            toolButton(.bucket, systemName: "drop.fill", key: "f", metrics: metrics)
            toolButton(.brush, systemName: brushStyle.symbolName, key: "b", metrics: metrics)
            selectedColorButton(metrics)
            toolButton(.stamp, systemName: stamp.symbolName, key: "s", metrics: metrics)
            toolButton(.eraser, systemName: "eraser.fill", key: "e", metrics: metrics)
            Spacer(minLength: 0)
        }
        .disabled(!canUseDrawingControls)
    }

    private func selectedColorButton(_ metrics: ToolbarMetrics) -> some View {
        Button {
            showingPalette.toggle()
            showingBrushSize = false
        } label: {
            PaintSwatch(color: selectedColor, effect: effect)
                .frame(width: metrics.colorSize, height: metrics.colorSize)
                .overlay(Circle().stroke(.white, lineWidth: 4))
                .overlay(Circle().stroke(.brown.opacity(0.72), lineWidth: 3))
                .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        .roundHover()
        .keyboardShortcut("c", modifiers: [])
        .accessibilityLabel("Choose color")
        .accessibilityValue(Text(paintDescription))
    }

    /// The paint effects in rows of equal length (the last may be shorter), so each swatch stays big enough to tap.
    private var effectRows: [[PaintEffect]] {
        let all = PaintEffect.allCases
        let perRow = (all.count + 1) / 2
        return stride(from: 0, to: all.count, by: perRow).map { Array(all[$0..<min($0 + perRow, all.count)]) }
    }

    private func paletteOverlay(_ metrics: ToolbarMetrics, in size: CGSize) -> some View {
        // The swatches shrink to fit whatever room is left beside (or between) the toolbars.
        let available = metrics.isPortrait
            ? CGSize(width: size.width - 32, height: size.height - metrics.barHeight * 2 - 24)
            : CGSize(width: size.width - metrics.sideWidth - metrics.paintSideWidth - 32, height: size.height - 24)
        // Extra cells for the recent colors and "More colors".
        let recents = recentColors
        // Extra cells for the recent colors, "More colors" and the surprise die.
        let grid = PaletteGrid(count: palette.count + recents.count + 3 + (showsCatcher ? 1 : 0), extraRows: 3 + effectRows.count - 1, available: available, maxCell: metrics.large ? 88 : 72)
        // The effects are as wide as the color grid, with smaller swatches if a row doesn't fit at full size.
        let gridWidth = CGFloat(grid.columns) * grid.cell + CGFloat(grid.columns - 1) * grid.spacing
        let effectCount = CGFloat(effectRows[0].count)
        let effectSize = min(grid.cell * 0.89, (gridWidth - (effectCount - 1) * grid.spacing * 0.6) / effectCount)

        return VStack(spacing: grid.spacing) {
            // The close button shares the top row, so it takes no height from the swatches.
            HStack(spacing: grid.spacing * 0.6) {
                numbersSwitch(height: min(grid.cell * 0.7, 52))
                closePaletteButton(size: min(grid.cell * 0.7, 52))
            }
            .frame(width: gridWidth)

            lineColorRow(size: min(grid.cell * 0.62, 46))
                .frame(width: gridWidth)

            VStack(spacing: grid.spacing * 0.6) {
                ForEach(effectRows.indices, id: \.self) { row in
                    HStack(spacing: grid.spacing * 0.6) {
                        ForEach(effectRows[row]) { option in
                            effectButton(option, size: effectSize)
                        }
                    }
                }
            }
            .frame(width: gridWidth)

            LazyVGrid(
                columns: Array(repeating: GridItem(.fixed(grid.cell), spacing: grid.spacing), count: grid.columns),
                spacing: grid.spacing
            ) {
                ForEach(Array(palette.enumerated()), id: \.element.name) { index, swatch in
                    colorButton(swatch, size: grid.cell * 0.89)
                        // Color by number: the first eight colors wear their numbers.
                        .overlay(alignment: .topLeading) {
                            if showNumbers && index < 8 {
                                Text(index + 1, format: .number)
                                    .font(.system(size: max(12, grid.cell * 0.24), weight: .heavy, design: .rounded))
                                    .foregroundStyle(.black.opacity(0.8))
                                    .frame(minWidth: grid.cell * 0.34, minHeight: grid.cell * 0.34)
                                    .background(.white, in: Circle())
                                    .offset(x: -grid.cell * 0.06, y: -grid.cell * 0.06)
                                    .allowsHitTesting(false)
                                    .accessibilityHidden(true)
                            }
                        }
                        // Today's color wears a little sun, so it's easy to find for the daily challenge.
                        .overlay(alignment: .bottomTrailing) {
                            if swatch.name == todaysColorName {
                                Image(systemName: "sun.max.fill")
                                    .font(.system(size: max(10, grid.cell * 0.2), weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(3)
                                    .background(Color(red: 1.0, green: 0.62, blue: 0.12), in: Circle())
                                    .overlay(Circle().stroke(.white, lineWidth: 1.5))
                                    .offset(x: grid.cell * 0.04, y: grid.cell * 0.04)
                                    .allowsHitTesting(false)
                                    .accessibilityHidden(true)
                            }
                        }
                }
                ForEach(recents, id: \.self) { color in
                    colorButton(PaletteColor("Custom color", color), size: grid.cell * 0.89, speaksName: false)
                }
                customColorButton(size: grid.cell * 0.89)
                mixerButton(size: grid.cell * 0.89)
                if showsCatcher {
                    catcherButton(size: grid.cell * 0.89)
                }
                surpriseColorButton(size: grid.cell * 0.89)
            }
            // A lazy grid takes all the width it is offered, which would stretch the panel over the toolbar.
            .frame(width: gridWidth)
        }
        .padding(grid.padding)
        .background(Color(red: 0.88, green: 0.88, blue: 1.0).opacity(0.82), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.5), lineWidth: 2)
        )
        .frame(
            maxWidth: .infinity,
            maxHeight: .infinity,
            alignment: metrics.isPortrait ? .bottom : (leftHanded ? .leading : .trailing)
        )
        .padding(leftHanded ? .leading : .trailing, metrics.isPortrait ? 0 : metrics.paintSideWidth + 18)
        .padding(.bottom, metrics.isPortrait ? metrics.barHeight + 8 : 0)
    }

    private func brushSizeOverlay(_ metrics: ToolbarMetrics) -> some View {
        let preview = Group {
            if tool == .stamp {
                // Stamps are drawn 2.4 times the brush size across; the preview is capped to fit its box.
                Image(systemName: stamp.symbolName)
                    .font(.system(size: min(54, brushSize * 1.6), weight: .bold))
                    .foregroundStyle(effect == .rainbow ? PaintEffect.rainbowColors[0] : selectedColor)
            } else {
                Circle()
                    .fill(tool == .eraser ? .white : selectedColor)
                    .overlay(Circle().stroke(.black.opacity(0.25), lineWidth: 1))
                    .frame(width: brushSize, height: brushSize)
            }
        }
        .frame(width: 58, height: 58)

        // The largest iPads get bigger brush and stamp buttons, in step with the bigger toolbar.
        let pickerSize: CGFloat = metrics.large ? 54 : 44

        let slider = Slider(value: $brushSize, in: (tool == .stamp ? 8 : 2)...46)
            .tint(.softOrange)
            .accessibilityLabel(tool == .stamp ? Text("Stamp size") : (tool == .eraser ? Text("Eraser size") : Text("Brush size")))

        let panel = Group {
            if metrics.isPortrait {
                VStack(spacing: 10) {
                    if tool == .stamp {
                        stampPicker(axis: .horizontal, size: pickerSize)
                    } else if tool == .brush {
                        brushPicker(axis: .horizontal, size: pickerSize)
                    }

                    HStack(spacing: 18) {
                        preview

                        slider
                            .frame(maxWidth: metrics.large ? 240 : 180)
                    }

                    sizePresets(axis: .horizontal)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            } else {
                HStack(spacing: 8) {
                    if tool == .stamp {
                        stampPicker(axis: .vertical, size: pickerSize)
                    } else if tool == .brush {
                        brushPicker(axis: .vertical, size: pickerSize)
                    }

                    VStack(spacing: 18) {
                        preview

                        // Rotation doesn't change layout size, so reserve the rotated footprint
                        // (narrow and tall) or the slider spills over the preview above it.
                        slider
                            .frame(width: 150)
                            .rotationEffect(.degrees(-90))
                            .frame(width: 44, height: 150)
                    }
                    .frame(width: 86, height: 238)

                    sizePresets(axis: .vertical)
                }
                .padding(16)
            }
        }
        .background(Color(red: 0.88, green: 0.88, blue: 1.0).opacity(0.86), in: RoundedRectangle(cornerRadius: 28, style: .continuous))

        return panel
            .frame(
                maxWidth: .infinity,
                maxHeight: .infinity,
                alignment: metrics.isPortrait ? .bottom : (leftHanded ? .leading : .trailing)
            )
            .padding(leftHanded ? .leading : .trailing, metrics.isPortrait ? 0 : metrics.paintSideWidth + 8)
            .padding(.bottom, metrics.isPortrait ? metrics.barHeight + 8 : 0)
    }

    private func toolbarButton(
        systemName: String,
        tint: Color,
        label: LocalizedStringKey,
        metrics: ToolbarMetrics,
        isEnabled: Bool = true,
        requiresCanvas: Bool = true,
        shortcut: KeyboardShortcut? = nil,
        action: @escaping () -> Void
    ) -> some View {
        let enabled = isEnabled && !isInteractionBlocked && (canvasReady || !requiresCanvas)
        return Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: metrics.buttonSize * 0.43, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: metrics.buttonSize, height: metrics.buttonSize)
                .background(tint, in: Circle())
        }
        .buttonStyle(SquishButtonStyle())
        .roundHover()
        .keyboardShortcut(shortcut)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.55)
        // Undo and redo light up gently as they become useful, rather than snapping on.
        .animation(.easeInOut(duration: 0.2), value: enabled)
        // A trackpad or mouse pointer resting on the button shows its name.
        .help(Text(label))
        .accessibilityLabel(Text(label))
    }

    private func toolButton(_ buttonTool: ColoringTool, systemName: String, key: KeyEquivalent, metrics: ToolbarMetrics) -> some View {
        Button {
            showingPalette = false
            // Tapping the active brush or eraser again toggles the size picker.
            showingBrushSize = buttonTool != .bucket && tool == buttonTool && !showingBrushSize
            tool = buttonTool
            if buttonTool != .eraser {
                lastPaintTool = buttonTool
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Image(systemName: systemName)
                .font(.system(size: metrics.toolSize * 0.44, weight: .bold))
                .foregroundStyle(tool == buttonTool ? .white : .black.opacity(0.72))
                .shadow(color: .black.opacity(tool == buttonTool && effect != .plain ? 0.35 : 0), radius: 2)
                .frame(width: metrics.toolSize, height: metrics.toolSize)
                .background {
                    if tool == buttonTool {
                        PaintSwatch(color: selectedColor, effect: effect)
                    } else {
                        Circle().fill(.white.opacity(0.86))
                    }
                }
                .overlay(Circle().stroke(.white, lineWidth: tool == buttonTool ? 4 : 2))
                .overlay(alignment: .bottomTrailing) {
                    if mirror && (buttonTool == .brush || buttonTool == .stamp) {
                        Image(systemName: mirrorStyle.badgeSymbolName)
                            .font(.system(size: metrics.toolSize * 0.2, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(width: metrics.toolSize * 0.38, height: metrics.toolSize * 0.38)
                            .background(Color.softOrange, in: Circle())
                            .overlay(Circle().stroke(.white, lineWidth: 2))
                            .offset(x: 4, y: 4)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .animation(.spring(duration: 0.25), value: mirror)
                .shadow(color: .black.opacity(0.14), radius: 4, y: 2)
                // The chosen tool springs up a touch bigger than the rest.
                .scaleEffect(tool == buttonTool && !reduceMotionForToast ? 1.1 : 1)
                .animation(.spring(response: 0.3, dampingFraction: 0.55), value: tool)
        }
        .buttonStyle(SquishButtonStyle())
        .roundHover()
        .keyboardShortcut(key, modifiers: [])
        .help(Text(buttonTool.label))
        .accessibilityLabel(Text(buttonTool.label))
        .accessibilityAddTraits(tool == buttonTool ? .isSelected : [])
    }

    /// A tap picks the color; touching and holding shows its lighter and darker shades.
    /// Not a Button: a Button would also pick the color when a long press lets go.
    private func colorButton(_ swatch: PaletteColor, size: CGFloat, speaksName: Bool = true) -> some View {
        let color = swatch.color
        let key = speaksName ? swatch.name : color.hexString
        let showsShades = Binding(
            get: { shadeSourceName == key },
            set: { if !$0 { shadeSourceName = nil } }
        )
        return Circle()
            .fill(color)
            .frame(width: size, height: size)
            .overlay(Circle().stroke(.white, lineWidth: selectedColor == color && effect != .rainbow ? 5 : 2))
            .overlay(Circle().stroke(.brown.opacity(0.7), lineWidth: 2))
            .shadow(color: .black.opacity(0.16), radius: 4, y: 2)
            .contentShape(Circle())
            .contentShape(.hoverEffect, Circle())
            .hoverEffect(.lift)
            // One gesture, so exactly one thing happens: a hold shows the shades, and only a touch
            // that lets go sooner counts as a tap.
            .gesture(
                LongPressGesture(minimumDuration: 0.45)
                    .exclusively(before: TapGesture())
                    .onEnded { value in
                        switch value {
                        case .first:
                            shadeSourceName = key
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        case .second:
                            pickColor(color, name: speaksName ? swatch.name : nil)
                        }
                    }
            )
            .popover(isPresented: showsShades, arrowEdge: .top) {
                shadesRow(of: swatch, size: size, speaksName: speaksName)
                    .presentationCompactAdaptation(.popover)
            }
            .accessibilityElement()
            .accessibilityLabel(Text(swatch.name))
            .accessibilityAddTraits(.isButton)
            .accessibilityAddTraits(selectedColor == color && effect != .rainbow ? .isSelected : [])
            .accessibilityAction {
                pickColor(color, name: speaksName ? swatch.name : nil)
            }
            .accessibilityAction(named: Text("Shades")) {
                shadeSourceName = key
            }
    }

    /// Two lighter and two darker versions of a palette color, around the color itself.
    private func shadesRow(of swatch: PaletteColor, size: CGFloat, speaksName: Bool) -> some View {
        let base = UIColor(swatch.color)
        var white: CGFloat = 0
        base.getWhite(&white, alpha: nil)
        // Black has no darker side, so it gets grays from light to dark instead.
        let shades: [(Color, Bool)] = white < 0.12
            ? [0.8, 0.6, 0.4, 0.2].map { (Color(base.mixed(withWhite: $0)), false) } + [(swatch.color, true)]
            : [
                (Color(base.mixed(withWhite: 0.6)), false),
                (Color(base.mixed(withWhite: 0.32)), false),
                (swatch.color, true),
                (Color(base.mixed(withBlack: 0.3)), false),
                (Color(base.mixed(withBlack: 0.55)), false)
            ]
        let cell = min(size, 64)
        return HStack(spacing: 12) {
            ForEach(Array(shades.enumerated()), id: \.offset) { _, shade in
                let (color, isOriginal) = shade
                Button {
                    shadeSourceName = nil
                    pickColor(color, name: isOriginal && speaksName ? swatch.name : nil)
                    if !isOriginal {
                        rememberRecentColor(color)
                    }
                } label: {
                    Circle()
                        .fill(color)
                        .frame(width: cell, height: cell)
                        .overlay(Circle().stroke(.white, lineWidth: isOriginal ? 4 : 2))
                        .overlay(Circle().stroke(.brown.opacity(0.5), lineWidth: 1.5))
                        .shadow(color: .black.opacity(0.14), radius: 3, y: 2)
                }
                .buttonStyle(.plain)
                .roundHover()
                .accessibilityLabel(isOriginal ? Text(swatch.name) : Text("Shade of \(swatch.name)"))
            }
        }
        .padding(16)
    }

    /// Any color at all, through the system color picker, behind a swatch that looks like the others.
    private func customColorButton(size: CGFloat) -> some View {
        let isSelected = selectedColor == customColor && effect != .rainbow
        return ZStack {
            Circle()
                .strokeBorder(
                    AngularGradient(colors: PaintEffect.rainbowColors + [PaintEffect.rainbowColors[0]], center: .center),
                    lineWidth: size * 0.16
                )
            Circle()
                .fill(customColor)
                .padding(size * 0.22)
            Circle()
                .stroke(.white, lineWidth: isSelected ? 5 : 2)

            // The system picker's own well is about 28 points; scaled up and nearly invisible, it takes the taps.
            ColorPicker("More colors", selection: $customColor, supportsOpacity: false)
                .labelsHidden()
                .scaleEffect(size / 28)
                .opacity(0.02)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.16), radius: 4, y: 2)
        .onChange(of: customColor) {
            // The palette stays open: closing it would also close the picker mid-choice.
            selectedColor = customColor
            if effect == .rainbow {
                effect = .plain
            }
            if tool == .eraser {
                tool = lastPaintTool
            }
        }
    }

    private func effectButton(_ option: PaintEffect, size: CGFloat) -> some View {
        Button {
            if effect != option {
                ColorSpeaker.shared.say(option.title)
            }
            effect = option
            if tool == .eraser {
                tool = lastPaintTool
            }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            StickerBook.shared.recordEffect(option)
            if StickerBook.shared.justEarned().contains(.patternPro) {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                showStickerToast(.patternPro)
            }
        } label: {
            PaintSwatch(color: selectedColor, effect: option)
                .frame(width: size, height: size)
                .overlay(Circle().stroke(.white, lineWidth: effect == option ? 5 : 2))
                .overlay(Circle().stroke(.brown.opacity(0.7), lineWidth: 2))
                .shadow(color: .black.opacity(0.16), radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        .roundHover()
        .help(Text(option.title))
        .accessibilityLabel(Text(option.title))
        .accessibilityAddTraits(effect == option ? .isSelected : [])
    }

    /// The brush styles and the mirror switch, in lines of four (columns in landscape) so they fit an iPhone.
    private func brushPicker(axis: Axis, size: CGFloat = 44) -> some View {
        let outer = axis == .horizontal ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        let inner = axis == .horizontal ? AnyLayout(HStackLayout(spacing: 8)) : AnyLayout(VStackLayout(spacing: 8))
        // nil stands for the mirror switch, which always comes last.
        let items: [BrushStyle?] = BrushStyle.allCases + [nil]
        let perLine = 4
        let lines = stride(from: 0, to: items.count, by: perLine).map { Array(items[$0..<min($0 + perLine, items.count)]) }

        return outer {
            ForEach(lines.indices, id: \.self) { line in
                inner {
                    ForEach(lines[line], id: \.self) { style in
                        if let style {
                            pickerButton(systemName: style.symbolName, title: style.title, isSelected: brushStyle == style, size: size) {
                                brushStyle = style
                                ColorSpeaker.shared.say(style.title)
                                StickerBook.shared.recordBrush(style)
                                if StickerBook.shared.justEarned().contains(.brushExplorer) {
                                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                                    showStickerToast(.brushExplorer)
                                }
                            }
                        } else {
                            mirrorButton(size: size)
                        }
                    }
                }
            }
        }
    }

    /// Steps mirror drawing through off, side to side, and all four corners; shared by the brush and stamp panels.
    private func mirrorButton(size: CGFloat) -> some View {
        pickerButton(
            systemName: mirror ? mirrorStyle.symbolName : MirrorStyle.sides.symbolName,
            title: mirror ? mirrorStyle.title : String(localized: "Mirror"),
            isSelected: mirror,
            size: size,
            action: stepMirror
        )
        .accessibilityValue(mirror ? Text(mirrorStyle.title) : Text("Off"))
    }

    /// Off, then side to side, four corners, snowflake, and off again.
    private func stepMirror() {
        if !mirror {
            mirror = true
            mirrorStyle = .sides
        } else {
            switch mirrorStyle {
            case .sides: mirrorStyle = .kaleidoscope
            case .kaleidoscope: mirrorStyle = .snowflake
            case .snowflake:
                mirror = false
                mirrorStyle = .sides
            }
        }
        ColorSpeaker.shared.say(mirror ? mirrorStyle.title : String(localized: "Off"))
        if mirror {
            StickerBook.shared.recordMirror(mirrorStyle)
            if StickerBook.shared.justEarned().contains(.mirrorMaster) {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                showStickerToast(.mirrorMaster)
            }
        }
    }

    private func pickerButton(systemName: String, title: String, isSelected: Bool, size: CGFloat = 44, action: @escaping () -> Void) -> some View {
        Button {
            action()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        } label: {
            Image(systemName: systemName)
                .font(.system(size: size * 0.45, weight: .bold))
                .foregroundStyle(isSelected ? .white : .black.opacity(0.72))
                .frame(width: size, height: size)
                .background(isSelected ? Color.softOrange : .white.opacity(0.86), in: Circle())
        }
        .buttonStyle(.plain)
        .roundHover()
        .help(Text(title))
        .accessibilityLabel(Text(title))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// The stamps and the mirror switch, in lines of at most five (columns in landscape) so they fit an iPhone.
    /// Stamps unlocked in the sticker book join the end.
    private func stampPicker(axis: Axis, size: CGFloat = 44) -> some View {
        // A shorter last line starts where the others do instead of floating in the middle.
        let outer = axis == .horizontal ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        let inner = axis == .horizontal ? AnyLayout(HStackLayout(spacing: 8)) : AnyLayout(VStackLayout(spacing: 8))
        // nil stands for the mirror switch, which always comes last.
        let items: [StampShape?] = StampShape.available + [nil]
        let perLine = 5
        let lines = stride(from: 0, to: items.count, by: perLine).map { Array(items[$0..<min($0 + perLine, items.count)]) }

        // Five lines show at once; with more stamps than that the picker scrolls (its scroll bar shows), so it never outgrows a small iPhone.
        let shownLines = CGFloat(min(lines.count, Self.stampLinesShown))
        let shownLength = shownLines * size + (shownLines - 1) * 8
        let lineWidth = CGFloat(min(items.count, perLine)) * size + CGFloat(min(items.count, perLine) - 1) * 8

        return ScrollView(axis == .horizontal ? .vertical : .horizontal, showsIndicators: lines.count > Self.stampLinesShown) {
            outer {
                ForEach(lines.indices, id: \.self) { line in
                    inner {
                        ForEach(lines[line], id: \.self) { shape in
                            if let shape {
                                stampButton(shape, size: size)
                            } else {
                                mirrorButton(size: size)
                            }
                        }
                    }
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(
            width: axis == .vertical ? shownLength : lineWidth,
            height: axis == .horizontal ? shownLength : lineWidth
        )
    }

    private static let stampLinesShown = 5

    private func stampButton(_ shape: StampShape, size: CGFloat) -> some View {
        pickerButton(systemName: shape.symbolName, title: shape.title, isSelected: stamp == shape, size: size) {
            stamp = shape
            ColorSpeaker.shared.say(shape.title)
            StickerBook.shared.recordStamp(shape)
            if StickerBook.shared.justEarned().contains(.stampFan) {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                showStickerToast(.stampFan)
            }
        }
    }

    private var recentColors: [Color] {
        recentColorsRaw.split(separator: ",").compactMap { Color(hex: String($0)) }
    }

    /// Keeps a "More colors" pick in the palette, unless the palette already has it.
    private func rememberRecentColor(_ color: Color) {
        let hex = color.hexString
        guard !palette.contains(where: { $0.color.hexString == hex }) else { return }
        var list = recentColorsRaw.split(separator: ",").map(String.init).filter { $0 != hex }
        list.insert(hex, at: 0)
        recentColorsRaw = list.prefix(Self.recentColorLimit).joined(separator: ",")
    }

    /// Spoken value of the color button, like "Blue, Glitter".
    private var paintDescription: String {
        if effect == .rainbow {
            return effect.title
        }
        let name = palette.first { $0.color == selectedColor }?.name ?? String(localized: "Custom color")
        return effect == .plain ? name : "\(name), \(effect.title)"
    }

    /// Does what the iPad's Apple Pencil settings ask for on a double-tap or an Apple Pencil Pro squeeze.
    private func handlePencilAction(_ action: UIPencilPreferredAction) {
        guard canUseDrawingControls else { return }
        switch action {
        case .switchEraser:
            dismissOverlays()
            tool = tool == .eraser ? lastPaintTool : .eraser
        case .switchPrevious:
            dismissOverlays()
            tool = previousTool
        case .showColorPalette:
            withAnimation(.easeOut(duration: 0.15)) {
                showingBrushSize = false
                showingPalette.toggle()
            }
        case .showInkAttributes:
            guard tool != .bucket else { return }
            withAnimation(.easeOut(duration: 0.15)) {
                showingPalette = false
                showingBrushSize.toggle()
            }
        default:
            // Apple Pencil Pro's squeeze defaults to the tool palette; here that is the colors.
            guard #available(iOS 17.5, *), action == .showContextualPalette else { return }
            withAnimation(.easeOut(duration: 0.15)) {
                showingBrushSize = false
                showingPalette.toggle()
            }
        }
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func dismissOverlays() {
        guard showingPalette || showingBrushSize else { return }
        withAnimation(.easeOut(duration: 0.15)) {
            showingPalette = false
            showingBrushSize = false
        }
    }

    private func undo() {
        guard canUseDrawingControls, canUndo else { return }
        SoundEffects.shared.play(.undo)
        commandCounter += 1
        command = .undo(commandCounter)
    }

    private func redo() {
        guard canUseDrawingControls, canRedo else { return }
        SoundEffects.shared.play(.redo)
        commandCounter += 1
        command = .redo(commandCounter)
    }

    /// One stray tap on the trash can shouldn't wipe a whole picture, so it asks first.
    private func confirmReset() {
        guard canUseDrawingControls else { return }
        showingPalette = false
        showingBrushSize = false
        showingResetConfirmation = true
    }

    private func resetPage() {
        commandCounter += 1
        command = .reset(commandCounter)
        showingPalette = false
        showingBrushSize = false
    }

    private func goBack() {
        guard !isLeaving else { return }
        guard canvasReady else {
            onBack()
            return
        }
        isLeaving = true
        commandCounter += 1
        command = .close(commandCounter)
    }

    private func finishArtwork() {
        guard canUseDrawingControls, hasArt else { return }
        isSaving = true
        dismissOverlays()
        commandCounter += 1
        command = .save(commandCounter)
    }

    private func saveSnapshot(_ image: UIImage?) {
        // A snapshot from a save that a page reload already cancelled.
        guard isSaving else { return }
        guard let image else {
            showPhotoError("Something went wrong while making the picture. Please try again.")
            return
        }

        let signed = PictureSignature.sign(PictureFrame.current.apply(to: image))
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in
                    showPhotoError("Ask a grown-up to allow Mo the Painter to add photos in the Settings app, then try again.")
                }
                return
            }

            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: signed)
            } completionHandler: { success, _ in
                Task { @MainActor in
                    if success {
                        // isSaving stays on so Done can't start another save while the screen celebrates and leaves.
                        celebrationPicture = image
                        onFinished()
                        withAnimation(.easeOut(duration: 0.2)) { showingCelebration = true }
                    } else {
                        showPhotoError("The picture could not be saved to Photos. Please try again.")
                    }
                }
            }
        }
    }

    private func showPhotoError(_ message: String.LocalizationValue) {
        isSaving = false
        photoErrorMessage = String(localized: message)
        showingPhotoError = true
    }
}

/// Confetti and a bouncing star over the page, without a dimmed backdrop or a message to dismiss:
/// the artist can keep coloring right through it.
private struct PageCompleteBurst: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popped = false

    var body: some View {
        ZStack {
            if !reduceMotion {
                ConfettiView()
                    .ignoresSafeArea()
            }

            Image(systemName: "star.fill")
                .font(.system(size: 96, weight: .bold))
                .foregroundStyle(Color.paletteYellow)
                .shadow(color: .black.opacity(0.2), radius: 6, y: 4)
                .scaleEffect(popped || reduceMotion ? 1 : 0.3)
                .opacity(popped ? 1 : 0)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.5)) { popped = true }
            try? await Task.sleep(for: .seconds(1.4))
            withAnimation(.easeIn(duration: 0.4)) { popped = false }
        }
    }
}

/// Toolbar sizes for the space the coloring screen has. Landscape puts the controls in side columns;
/// portrait (iPhone, iPad split view) puts them in rows above and below the page. Small screens get
/// smaller buttons so every control still fits; the largest iPads get bigger ones.
struct ToolbarMetrics {
    /// UserDefaults key for the grown-ups' "Bigger buttons" switch.
    static let biggerKey = "ColorBuddySwift.biggerButtons"
    static let leftHandedKey = "ColorBuddySwift.leftHanded"

    let isPortrait: Bool
    let compact: Bool
    /// A 12.9- or 13-inch iPad (or a window that big), where the regular buttons look tiny.
    let large: Bool
    /// Bigger buttons, for small hands; a phone-sized window has no room for them, so they stay as they are there.
    private let scale: CGFloat

    init(size: CGSize, bigger: Bool = false) {
        isPortrait = size.width < size.height
        let shortSide = isPortrait ? size.width : size.height
        compact = shortSide < 480
        large = shortSide >= 900
        scale = bigger && !compact ? 1.2 : 1
    }

    var buttonSize: CGFloat { (compact ? 46 : (large ? 68 : 60)) * scale }
    var toolSize: CGFloat { (compact ? 48 : (large ? 70 : 62)) * scale }
    var colorSize: CGFloat { (compact ? 54 : (large ? 82 : 72)) * scale }
    var spacing: CGFloat { compact ? 10 : (large ? 22 : 18) }
    var sideWidth: CGFloat { (compact ? 70 : (large ? 116 : 104)) * scale }
    var paintSideWidth: CGFloat { (compact ? 86 : (large ? 148 : 132)) * scale }
    var barHeight: CGFloat { (compact ? 70 : (large ? 108 : 96)) * scale }
}
