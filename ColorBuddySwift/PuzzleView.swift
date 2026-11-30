import SwiftUI

/// How many pieces a picture puzzle is cut into.
enum PuzzleSize: Int, CaseIterable, Identifiable {
    case four = 2
    case nine = 3
    case sixteen = 4

    static let key = "ColorBuddySwift.puzzleSize"

    var id: Int { rawValue }
    var side: Int { rawValue }
    var pieceCount: Int { rawValue * rawValue }
}

/// A finished drawing cut into square-ish pieces to drag back into place.
/// A faint copy of the picture sits under the board so the youngest children can match shapes,
/// and a piece dropped near its spot snaps in and stays there.
struct PuzzleView: View {
    let image: UIImage
    let onClose: () -> Void

    @AppStorage(PuzzleSize.key) private var sizeRaw = PuzzleSize.four.rawValue
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Piece: Identifiable {
        let id: Int
        let row: Int
        let column: Int
        let image: UIImage
        /// Where it rests while loose, as a fraction of the tray (0...1 on both axes).
        var spot: CGPoint
        var placed = false
    }

    @State private var pieces: [Piece] = []
    @State private var dragging: Int?
    @State private var dragOffset: CGSize = .zero
    /// Loose pieces drawn later sit on top; the one being moved always goes last.
    @State private var order: [Int] = []
    @State private var solved = false
    /// The piece that just snapped in, which flashes for a moment; `snaps` replays the flash.
    @State private var lastSnapped: Int?
    @State private var snaps = 0

    private var size: PuzzleSize { PuzzleSize(rawValue: sizeRaw) ?? .four }

    var body: some View {
        GeometryReader { proxy in
            let layout = Layout(container: proxy.size, imageSize: image.size)

            ZStack(alignment: .topLeading) {
                Evening.backdrop.ignoresSafeArea()

                board(layout)

                ForEach(drawOrder) { piece in
                    pieceView(piece, layout: layout)
                }

                header
                    .frame(width: proxy.size.width)

                if solved {
                    solvedOverlay
                        .frame(width: proxy.size.width, height: proxy.size.height)
                }
            }
        }
        .onAppear { if pieces.isEmpty { shuffle() } }
        .onChange(of: sizeRaw) { shuffle() }
    }

    // MARK: Layout

    /// The board takes the bigger part of the screen; the loose pieces wait in the rest.
    private struct Layout {
        let board: CGRect
        let tray: CGRect

        init(container: CGSize, imageSize: CGSize) {
            let top: CGFloat = 84
            let margin: CGFloat = 20
            let landscape = container.width > container.height
            let aspect = imageSize.height > 0 ? imageSize.width / imageSize.height : 1

            let boardArea: CGRect
            if landscape {
                boardArea = CGRect(x: margin, y: top, width: container.width * 0.6 - margin * 1.5, height: container.height - top - margin)
                tray = CGRect(x: container.width * 0.6, y: top, width: container.width * 0.4 - margin, height: container.height - top - margin)
            } else {
                boardArea = CGRect(x: margin, y: top, width: container.width - margin * 2, height: container.height * 0.58 - top)
                tray = CGRect(x: margin, y: container.height * 0.6, width: container.width - margin * 2, height: container.height * 0.4 - margin)
            }

            var width = boardArea.width
            var height = width / aspect
            if height > boardArea.height {
                height = boardArea.height
                width = height * aspect
            }
            board = CGRect(x: boardArea.midX - width / 2, y: boardArea.midY - height / 2, width: max(width, 1), height: max(height, 1))
        }

        func cellSize(_ side: Int) -> CGSize {
            CGSize(width: board.width / CGFloat(side), height: board.height / CGFloat(side))
        }

        func target(row: Int, column: Int, side: Int) -> CGPoint {
            let cell = cellSize(side)
            return CGPoint(x: board.minX + cell.width * (CGFloat(column) + 0.5), y: board.minY + cell.height * (CGFloat(row) + 0.5))
        }

        /// A loose piece's center, kept far enough inside the tray that the whole piece shows.
        func loose(_ spot: CGPoint, side: Int) -> CGPoint {
            let cell = cellSize(side)
            let insetX = min(cell.width * 0.5, tray.width / 2)
            let insetY = min(cell.height * 0.5, tray.height / 2)
            return CGPoint(
                x: tray.minX + insetX + (tray.width - insetX * 2) * spot.x,
                y: tray.minY + insetY + (tray.height - insetY * 2) * spot.y
            )
        }

        func spot(for point: CGPoint, side: Int) -> CGPoint {
            let cell = cellSize(side)
            let insetX = min(cell.width * 0.5, tray.width / 2)
            let insetY = min(cell.height * 0.5, tray.height / 2)
            let width = max(tray.width - insetX * 2, 1)
            let height = max(tray.height - insetY * 2, 1)
            return CGPoint(
                x: min(max((point.x - tray.minX - insetX) / width, 0), 1),
                y: min(max((point.y - tray.minY - insetY) / height, 0), 1)
            )
        }
    }

    private var drawOrder: [Piece] {
        let placed = pieces.filter(\.placed)
        let loose = order.compactMap { id in pieces.first { $0.id == id && !$0.placed } }
        return placed + loose
    }

    // MARK: Views

    private var header: some View {
        HStack(spacing: 12) {
            ForEach(PuzzleSize.allCases) { option in
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    sizeRaw = option.rawValue
                } label: {
                    Text(verbatim: "\(option.pieceCount)")
                        .font(.system(.title3, design: .rounded).weight(.heavy))
                        .foregroundStyle(option == size ? Color.appLavender : .white)
                        .frame(width: 52, height: 48)
                        .background(option == size ? Color.white : Color.black.opacity(0.18), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("\(option.pieceCount) pieces"))
                .accessibilityAddTraits(option == size ? .isSelected : [])
            }

            Spacer()

            Button {
                shuffle()
            } label: {
                Image(systemName: "shuffle")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Color.paletteGreen, in: Circle())
            }
            .buttonStyle(.plain)
            .roundHover()
            .accessibilityLabel("Mix up the pieces")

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
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, 20)
        .padding(.top, 18)
    }

    private func board(_ layout: Layout) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.white)
                .shadow(color: .black.opacity(0.18), radius: 8, y: 5)
            Image(uiImage: image)
                .resizable()
                .opacity(0.14)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            // Faint lines where the pieces go.
            Path { path in
                let cell = layout.cellSize(size.side)
                for index in 1..<size.side {
                    let x = cell.width * CGFloat(index)
                    let y = cell.height * CGFloat(index)
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: layout.board.height))
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: layout.board.width, y: y))
                }
            }
            .stroke(Color.appLavender.opacity(0.35), style: StrokeStyle(lineWidth: 2, dash: [6, 6]))
        }
        .frame(width: layout.board.width, height: layout.board.height)
        .offset(x: layout.board.minX, y: layout.board.minY)
        .accessibilityHidden(true)
    }

    private func pieceView(_ piece: Piece, layout: Layout) -> some View {
        let cell = layout.cellSize(size.side)
        let home = piece.placed
            ? layout.target(row: piece.row, column: piece.column, side: size.side)
            : layout.loose(piece.spot, side: size.side)
        let isDragging = dragging == piece.id
        let center = CGPoint(
            x: home.x + (isDragging ? dragOffset.width : 0),
            y: home.y + (isDragging ? dragOffset.height : 0)
        )
        // Loose pieces are a touch smaller so a 16-piece tray still fits on an iPhone.
        let scale: CGFloat = piece.placed ? 1 : (isDragging ? 1 : 0.86)

        return Image(uiImage: piece.image)
            .resizable()
            .frame(width: cell.width, height: cell.height)
            .clipShape(RoundedRectangle(cornerRadius: piece.placed ? 0 : 8, style: .continuous))
            .overlay {
                if !piece.placed {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(.white, lineWidth: 3)
                }
            }
            .shadow(color: .black.opacity(piece.placed ? 0 : (isDragging ? 0.35 : 0.2)), radius: isDragging ? 10 : 4, y: isDragging ? 8 : 3)
            .scaleEffect(scale)
            .overlay {
                if piece.placed && lastSnapped == piece.id && !reduceMotion {
                    SnapGlow().id(snaps)
                }
            }
            .allowsHitTesting(!piece.placed && !solved)
            .gesture(
                DragGesture(coordinateSpace: .global)
                    .onChanged { value in
                        if dragging != piece.id {
                            dragging = piece.id
                            order.removeAll { $0 == piece.id }
                            order.append(piece.id)
                        }
                        dragOffset = value.translation
                    }
                    .onEnded { value in
                        drop(piece.id, at: CGPoint(x: home.x + value.translation.width, y: home.y + value.translation.height), layout: layout)
                    }
            )
            .accessibilityElement()
            .accessibilityLabel(Text("Puzzle piece"))
            .accessibilityAddTraits(.isButton)
            .accessibilityHint(Text("Puts the piece in its place"))
            .accessibilityAction { place(piece.id) }
            .position(center)
    }

    private var solvedOverlay: some View {
        ZStack {
            if !reduceMotion {
                ConfettiView()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
            VStack(spacing: 16) {
                Text("You did it!")
                    .font(.system(.largeTitle, design: .rounded).weight(.heavy))
                    .foregroundStyle(Color.appLavender)
                HStack(spacing: 14) {
                    Button {
                        shuffle()
                    } label: {
                        Label("Play again", systemImage: "arrow.clockwise")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Color.paletteGreen, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    Button(action: onClose) {
                        Label("Done", systemImage: "checkmark")
                            .font(.system(.headline, design: .rounded).weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Color.softOrange, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(30)
            .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .shadow(color: .black.opacity(0.2), radius: 16, y: 8)
            .transition(.scale.combined(with: .opacity))
        }
    }

    // MARK: Actions

    private func drop(_ id: Int, at point: CGPoint, layout: Layout) {
        guard let index = pieces.firstIndex(where: { $0.id == id }) else { return }
        let piece = pieces[index]
        let target = layout.target(row: piece.row, column: piece.column, side: size.side)
        let cell = layout.cellSize(size.side)
        let close = abs(point.x - target.x) < cell.width * 0.4 && abs(point.y - target.y) < cell.height * 0.4

        withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.75)) {
            if close {
                pieces[index].placed = true
            } else if layout.tray.insetBy(dx: -cell.width / 2, dy: -cell.height / 2).contains(point) {
                pieces[index].spot = layout.spot(for: point, side: size.side)
            }
            // Dropped anywhere else, it springs back to where it was waiting.
            dragging = nil
            dragOffset = .zero
        }
        if close { snapped(id) }
    }

    /// VoiceOver and Switch Control put a piece straight into its spot.
    private func place(_ id: Int) {
        guard let index = pieces.firstIndex(where: { $0.id == id }), !pieces[index].placed else { return }
        withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.75)) {
            pieces[index].placed = true
        }
        snapped(id)
    }

    private func snapped(_ id: Int) {
        lastSnapped = id
        snaps += 1
        SoundEffects.shared.play(.stamp)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        guard pieces.allSatisfy(\.placed) else { return }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.65).delay(0.25)) { solved = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            SoundEffects.shared.playCelebration()
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            UIAccessibility.post(notification: .announcement, argument: String(localized: "You did it!"))
        }
    }

    private func shuffle() {
        let side = size.side
        let tiles = Self.cut(image, side: side)
        var made: [Piece] = []
        // Spread the loose pieces over a jittered grid, so they don't pile on top of each other.
        let slots = (0..<(side * side)).shuffled()
        for row in 0..<side {
            for column in 0..<side {
                let id = row * side + column
                let slot = slots[id]
                let spot = CGPoint(
                    x: (CGFloat(slot % side) + CGFloat.random(in: 0.2...0.8)) / CGFloat(side),
                    y: (CGFloat(slot / side) + CGFloat.random(in: 0.2...0.8)) / CGFloat(side)
                )
                let tile = id < tiles.count ? tiles[id] : image
                made.append(Piece(id: id, row: row, column: column, image: tile, spot: spot))
            }
        }
        withAnimation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.8)) {
            solved = false
            pieces = made
            order = made.map(\.id).shuffled()
            dragging = nil
            dragOffset = .zero
        }
    }

    /// Cuts the picture into side × side tiles, row by row.
    static func cut(_ image: UIImage, side: Int) -> [UIImage] {
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        format.opaque = true
        let tileSize = CGSize(width: image.size.width / CGFloat(side), height: image.size.height / CGFloat(side))
        var tiles: [UIImage] = []
        for row in 0..<side {
            for column in 0..<side {
                let renderer = UIGraphicsImageRenderer(size: tileSize, format: format)
                tiles.append(renderer.image { context in
                    UIColor.white.setFill()
                    context.fill(CGRect(origin: .zero, size: tileSize))
                    image.draw(at: CGPoint(x: -tileSize.width * CGFloat(column), y: -tileSize.height * CGFloat(row)))
                })
            }
        }
        return tiles
    }
}

/// A quick bright flash over a piece that just clicked into its spot.
private struct SnapGlow: View {
    @State private var faded = false

    var body: some View {
        Rectangle()
            .fill(.white.opacity(faded ? 0 : 0.55))
            .overlay(Rectangle().strokeBorder(Color.paletteYellow, lineWidth: faded ? 0 : 6))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .onAppear {
                withAnimation(.easeOut(duration: 0.55)) { faded = true }
            }
    }
}
