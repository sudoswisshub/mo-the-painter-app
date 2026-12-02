import SwiftUI

/// How a finished picture moves around Color World, and which part of the world it lives in.
enum WorldMotion {
    /// Up in the sky, drifting sideways and bobbing.
    case fly
    /// On the grass, walking with a little bob.
    case walk
    /// On the grass, bouncing along.
    case hop
    /// Along the road.
    case drive
    /// In the sea.
    case swim
    /// Standing in the grass, rocking gently: flowers, trees, houses.
    case sway

    enum Zone { case sky, land, road, sea }

    var zone: Zone {
        switch self {
        case .fly: .sky
        case .walk, .hop, .sway: .land
        case .drive: .road
        case .swim: .sea
        }
    }

    var moves: Bool { self != .sway }

    /// Points per second.
    var speed: CGFloat {
        switch self {
        case .fly: 34
        case .walk: 18
        case .hop: 24
        case .drive: 58
        case .swim: 26
        case .sway: 0
        }
    }
}

extension ColoringPage {
    /// Where this picture goes in Color World. Most follow their group; a few are picked out by hand.
    var worldMotion: WorldMotion {
        switch self {
        case .fish, .whale, .dolphin, .octopus, .jellyfish, .crab, .starfish, .seahorse, .turtle,
             .boat, .submarine, .anchor, .surfboard, .fishbowl, .swan, .crocodile:
            return .swim
        case .butterfly, .bee, .ladybug, .owl, .bird, .parrot, .dragonfly, .bat,
             .rocket, .plane, .helicopter, .hotairballoon, .ufo, .kite, .parachute, .balloons,
             .planets, .sun, .moon, .crescent, .rainbow, .snowflake, .ghost, .bubbles, .fireworks,
             .robin, .angel:
            return .fly
        case .reindeer, .santapanda:
            return .walk
        case .rabbit, .frog, .chick, .elf:
            return .hop
        case .trafficcone, .trafficlight:
            return .sway
        case .skateboard, .scooter, .bicycle, .motorbike, .icecreamtruck, .sled, .santabunny:
            return .drive
        default:
            break
        }
        let category = ColoringCategory.allCases.first { $0.pages.contains(self) }
        switch category {
        case .animals: return .walk
        case .vehicles: return .drive
        default: return .sway
        }
    }
}

/// Finished drawings with the white paper around them taken away, so they stand in the world on their own.
/// Made off the main thread and kept for as long as the drawing doesn't change.
@MainActor
@Observable
final class WorldSprites {
    static let shared = WorldSprites()

    struct Sprite {
        let image: UIImage
        /// The paper couldn't be taken away (the artist colored the background), so it shows as a framed picture.
        let framed: Bool
        let made: Date
    }

    private(set) var sprites: [UUID: Sprite] = [:]
    @ObservationIgnored private var making: Set<UUID> = []

    func sprite(for artwork: Artwork, preview: UIImage) -> Sprite? {
        if let sprite = sprites[artwork.id], sprite.made >= artwork.updated { return sprite }
        guard !making.contains(artwork.id) else { return sprites[artwork.id] }
        making.insert(artwork.id)
        let id = artwork.id
        let updated = artwork.updated
        Task.detached(priority: .utility) {
            let cut = WorldSprites.cutOut(preview)
            await MainActor.run {
                self.making.remove(id)
                if let cut {
                    self.sprites[id] = Sprite(image: cut.image, framed: cut.framed, made: updated)
                }
            }
        }
        return sprites[artwork.id]
    }

    /// Clears near-white pixels reachable from the edges, then trims to what's left.
    /// Small (at most 320 points across) because sprites are drawn small and there can be many.
    nonisolated static func cutOut(_ image: UIImage) -> (image: UIImage, framed: Bool)? {
        guard let source = image.cgImage else { return nil }
        let longest = max(source.width, source.height)
        guard longest > 0 else { return nil }
        let factor = min(1, 320 / CGFloat(longest))
        let width = max(1, Int(CGFloat(source.width) * factor))
        let height = max(1, Int(CGFloat(source.height) * factor))
        let bytesPerRow = width * 4
        var pixels = [UInt8](repeating: 0, count: bytesPerRow * height)
        let space = CGColorSpaceCreateDeviceRGB()
        let info = CGImageAlphaInfo.premultipliedLast.rawValue

        let drew: Bool = pixels.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                          bytesPerRow: bytesPerRow, space: space, bitmapInfo: info) else { return false }
            context.setFillColor(UIColor.white.cgColor)
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
            context.interpolationQuality = .high
            context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drew else { return nil }

        func isPaper(_ index: Int) -> Bool {
            let offset = index * 4
            return pixels[offset] > 232 && pixels[offset + 1] > 232 && pixels[offset + 2] > 232 && pixels[offset + 3] > 0
        }

        // Flood from every edge pixel through paper-white pixels.
        var stack: [Int] = []
        stack.reserveCapacity(width * 4)
        for x in 0..<width {
            stack.append(x)
            stack.append((height - 1) * width + x)
        }
        for y in 0..<height {
            stack.append(y * width)
            stack.append(y * width + width - 1)
        }
        var cleared = 0
        while let index = stack.popLast() {
            guard isPaper(index) else { continue }
            let offset = index * 4
            pixels[offset] = 0
            pixels[offset + 1] = 0
            pixels[offset + 2] = 0
            pixels[offset + 3] = 0
            cleared += 1
            let x = index % width
            let y = index / width
            if x > 0 { stack.append(index - 1) }
            if x < width - 1 { stack.append(index + 1) }
            if y > 0 { stack.append(index - width) }
            if y < height - 1 { stack.append(index + width) }
        }

        let total = width * height
        // Almost nothing cleared: the background is colored in. Show the whole picture, framed.
        if cleared < total / 20 {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let size = CGSize(width: width, height: height)
            let small = UIGraphicsImageRenderer(size: size, format: format).image { _ in
                image.draw(in: CGRect(origin: .zero, size: size))
            }
            return (small, true)
        }

        // Trim to the drawing, with a little room around it.
        var minX = width, minY = height, maxX = -1, maxY = -1
        for y in 0..<height {
            for x in 0..<width where pixels[(y * width + x) * 4 + 3] > 0 {
                minX = min(minX, x); maxX = max(maxX, x)
                minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        guard maxX >= minX, maxY >= minY else { return nil }

        let made: CGImage? = pixels.withUnsafeMutableBytes { buffer in
            CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                      bytesPerRow: bytesPerRow, space: space, bitmapInfo: info)?.makeImage()
        }
        // CGContext rows start at the top here, the same order the pixels were read in.
        let crop = CGRect(x: max(0, minX - 2), y: max(0, minY - 2),
                          width: min(width, maxX + 3) - max(0, minX - 2),
                          height: min(height, maxY + 3) - max(0, minY - 2))
        guard let cropped = made?.cropping(to: crop) else { return nil }
        return (UIImage(cgImage: cropped), false)
    }
}

/// A living place for every finished picture: fish swim in the sea, cars drive along the road,
/// animals walk on the grass and birds fly overhead. It grows as the artist finishes more pictures,
/// and tapping one makes it jump, play a note and say its name.
struct ColorWorldView: View {
    let artworkStore: ArtworkStore
    let onClose: () -> Void

    /// Most recent first; enough for a busy world without slowing older iPads down.
    static let maxResidents = 80

    @State private var sprites = WorldSprites.shared
    @State private var tapped: [UUID: Date] = [:]
    @State private var start = Date.now
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Resident: Identifiable {
        let id: UUID
        let page: ColoringPage
        let motion: WorldMotion
        let sprite: WorldSprites.Sprite
        /// Fixed per drawing, so each one keeps its place and pace every visit.
        let seeds: [CGFloat]
        /// Its place among the others in its part of the world.
        let slot: Int
        let slotCount: Int
    }

    private var residents: [Resident] {
        let finished = artworkStore.artworks.filter(\.isFinished).prefix(Self.maxResidents)
        var made: [(Artwork, ColoringPage, WorldMotion, WorldSprites.Sprite)] = []
        for artwork in finished {
            guard let page = artwork.page, let preview = artworkStore.preview(for: artwork),
                  let sprite = sprites.sprite(for: artwork, preview: preview) else { continue }
            // A framed picture (background colored in) stands on the grass like a painting.
            made.append((artwork, page, sprite.framed ? .sway : page.worldMotion, sprite))
        }
        var counts: [WorldMotion.Zone: Int] = [:]
        var slots: [UUID: Int] = [:]
        for item in made {
            slots[item.0.id] = counts[item.2.zone, default: 0]
            counts[item.2.zone, default: 0] += 1
        }
        return made.map { artwork, page, motion, sprite in
            Resident(id: artwork.id, page: page, motion: motion, sprite: sprite, seeds: Self.seeds(for: artwork.id),
                     slot: slots[artwork.id] ?? 0, slotCount: counts[motion.zone] ?? 1)
        }
    }

    private static func seeds(for id: UUID) -> [CGFloat] {
        let bytes = withUnsafeBytes(of: id.uuid) { Array($0) }
        return bytes.map { CGFloat($0) / 255 }
    }

    var body: some View {
        let residents = self.residents
        GeometryReader { proxy in
            let height = proxy.size.height
            let busiest = WorldMotion.Zone.allZones.map { zone in residents.filter { $0.motion.zone == zone }.count }.max() ?? 0
            // Wider with more pictures, so nobody is crowded; scrolls sideways past one screen.
            let width = min(max(proxy.size.width, CGFloat(busiest) * 150), proxy.size.width * 5)

            ZStack {
                ScrollView(.horizontal) {
                    ZStack(alignment: .topLeading) {
                        WorldScenery(evening: Evening.isEvening())
                            .frame(width: width, height: height)

                        // 30 frames a second is plenty for slow drifting, and spares the battery on 120 Hz screens.
                        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
                            let time = reduceMotion ? 0 : timeline.date.timeIntervalSince(start)
                            ZStack(alignment: .topLeading) {
                                ForEach(ordered(residents, height: height)) { resident in
                                    residentView(resident, time: time, now: timeline.date, world: CGSize(width: width, height: height))
                                }
                            }
                            .frame(width: width, height: height, alignment: .topLeading)
                        }
                    }
                    .frame(width: width, height: height)
                }
                .scrollIndicators(.hidden)

                VStack {
                    header
                    Spacer()
                    if residents.isEmpty {
                        emptyCard
                        Spacer()
                    }
                }
            }
        }
        .background(
            LinearGradient(colors: [Color(red: 0.45, green: 0.72, blue: 0.98), Color(red: 0.10, green: 0.38, blue: 0.75)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
        )
    }

    /// Farther back (higher up) first, so nearer pictures overlap them.
    private func ordered(_ residents: [Resident], height: CGFloat) -> [Resident] {
        residents.sorted { lane($0, height: height) < lane($1, height: height) }
    }

    // MARK: Placement

    private func baseSize(_ resident: Resident, height: CGFloat) -> CGFloat {
        let base = min(height * 0.17, 140)
        switch resident.motion {
        case .fly: return base * 0.8
        case .sway: return base * (resident.sprite.framed ? 0.9 : 1.1)
        case .drive: return base * 0.85
        default: return base
        }
    }

    /// The resting height of its center: each part of the world has a band of lanes.
    private func lane(_ resident: Resident, height: CGFloat) -> CGFloat {
        let pick = resident.seeds[1]
        let band: ClosedRange<CGFloat> = switch resident.motion.zone {
        case .sky: 0.14...0.32
        case .land: 0.43...0.54
        case .road: 0.645...0.665
        case .sea: 0.82...0.93
        }
        return height * (band.lowerBound + (band.upperBound - band.lowerBound) * pick)
    }

    private func residentView(_ resident: Resident, time: TimeInterval, now: Date, world: CGSize) -> some View {
        let size = baseSize(resident, height: world.height)
        let seeds = resident.seeds
        let phase = Double(seeds[2]) * .pi * 2
        let t = Double(time)

        var x: CGFloat
        if resident.motion.moves {
            let direction: CGFloat = seeds[3] > 0.5 ? 1 : -1
            let speed = resident.motion.speed * (0.75 + seeds[4] * 0.5)
            let span = world.width + size * 2
            let travelled = seeds[0] * span + direction * speed * CGFloat(t)
            x = travelled.truncatingRemainder(dividingBy: span)
            if x < 0 { x += span }
            x -= size
        } else {
            // Things that stay put are spread evenly along the grass.
            let step = world.width / CGFloat(max(resident.slotCount, 1))
            x = step * (CGFloat(resident.slot) + 0.3 + seeds[0] * 0.4)
        }

        // Offsets worked out in Double, then added to the CGFloat lane once.
        var bob: Double = 0
        var rotation: Double = 0
        switch resident.motion {
        case .fly:
            bob = sin(t * 0.9 + phase) * 14
            rotation = sin(t * 0.9 + phase) * 4
        case .walk:
            bob = -abs(sin(t * 4 + phase)) * 5
            rotation = sin(t * 4 + phase) * 2.5
        case .hop:
            bob = -abs(sin(t * 3 + phase)) * Double(size) * 0.28
        case .drive:
            bob = -abs(sin(t * 14 + phase)) * 1.5
        case .swim:
            bob = sin(t * 1.3 + phase) * 10
            rotation = sin(t * 1.3 + phase) * 5
        case .sway:
            rotation = sin(t * 1.1 + phase) * 3
        }

        // A tap makes it jump and grow for a moment.
        var scale: Double = 1
        if let tappedAt = tapped[resident.id] {
            let elapsed = now.timeIntervalSince(tappedAt)
            if elapsed < 0.7 {
                let lift = sin(Double.pi * elapsed / 0.7)
                scale += 0.3 * lift
                bob -= Double(size) * 0.35 * lift
            }
        }
        let y = lane(resident, height: world.height) + CGFloat(bob)

        return Group {
            if resident.sprite.framed {
                Image(uiImage: resident.sprite.image)
                    .resizable()
                    .scaledToFit()
                    .padding(5)
                    .background(.white)
                    .shadow(color: .black.opacity(0.22), radius: 4, y: 3)
            } else {
                Image(uiImage: resident.sprite.image)
                    .resizable()
                    .scaledToFit()
                    .shadow(color: .black.opacity(0.18), radius: 3, y: 3)
            }
        }
        .frame(width: size, height: size)
        .rotationEffect(.degrees(rotation), anchor: resident.motion == .sway ? .bottom : .center)
        .scaleEffect(CGFloat(scale))
        .contentShape(Rectangle())
        .onTapGesture { poke(resident) }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: resident.page.title))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { poke(resident) }
        .position(x: x, y: y)
    }

    private func poke(_ resident: Resident) {
        tapped[resident.id] = .now
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        SoundEffects.shared.play(.note(Int(resident.seeds[5] * 7.99)))
        // Its Talking Pictures recording, when there is one; otherwise its name.
        if !VoiceNotes.shared.play(resident.id) {
            ColorSpeaker.shared.say(resident.page.title, whenAsked: true)
        }
    }

    // MARK: Chrome

    private var header: some View {
        HStack {
            Text("Color World")
                .font(.system(.title, design: .rounded).weight(.heavy))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(Color.black.opacity(0.22), in: Circle())
            }
            .buttonStyle(.plain)
            .roundHover()
            .keyboardShortcut(.cancelAction)
            .help("Close")
            .accessibilityLabel("Close")
        }
        .padding(.horizontal, 24)
        .padding(.top, 18)
    }

    private var emptyCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "globe.europe.africa.fill")
                .font(.system(size: 44, weight: .bold))
                .foregroundStyle(Color.paletteGreen)
            Text("Finish a picture and it will come to life here!")
                .font(.system(.title3, design: .rounded).weight(.bold))
                .foregroundStyle(Color.appLavender)
                .multilineTextAlignment(.center)
        }
        .padding(28)
        .background(.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .shadow(color: .black.opacity(0.18), radius: 10, y: 6)
        .padding(24)
    }
}

extension WorldMotion.Zone {
    static let allZones: [WorldMotion.Zone] = [.sky, .land, .road, .sea]
}

/// The world's backdrop: sky (blue by day, starry in the evening), grass, a road, sand and the sea.
private struct WorldScenery: View {
    let evening: Bool

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height

            // Sky
            let skyTop = evening ? Color(red: 0.13, green: 0.14, blue: 0.36) : Color(red: 0.45, green: 0.72, blue: 0.98)
            let skyBottom = evening ? Color(red: 0.36, green: 0.30, blue: 0.62) : Color(red: 0.78, green: 0.91, blue: 1.0)
            context.fill(Path(CGRect(x: 0, y: 0, width: w, height: h * 0.42)),
                         with: .linearGradient(Gradient(colors: [skyTop, skyBottom]), startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.42)))

            if evening {
                var generator = SceneryRandom(seed: 7)
                for _ in 0..<Int(w / 18) {
                    let x = generator.next() * w
                    let y = generator.next() * h * 0.36
                    let r = 1 + generator.next() * 1.8
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r, height: r)), with: .color(.white.opacity(0.8)))
                }
                context.fill(Path(ellipseIn: CGRect(x: w - 150, y: h * 0.06, width: 70, height: 70)), with: .color(Color(red: 1, green: 0.96, blue: 0.8)))
            } else {
                context.fill(Path(ellipseIn: CGRect(x: w - 160, y: h * 0.05, width: 86, height: 86)), with: .color(Color.paletteYellow))
                var generator = SceneryRandom(seed: 3)
                for index in 0..<max(2, Int(w / 320)) {
                    let x = (CGFloat(index) + generator.next() * 0.6) * 320
                    let y = h * (0.06 + generator.next() * 0.16)
                    for puff in 0..<3 {
                        let rect = CGRect(x: x + CGFloat(puff) * 34, y: y - (puff == 1 ? 14 : 0), width: 70, height: 44)
                        context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.9)))
                    }
                }
            }

            // Hills and grass
            let grass = evening ? Color(red: 0.20, green: 0.45, blue: 0.32) : Color(red: 0.47, green: 0.80, blue: 0.40)
            let hill = evening ? Color(red: 0.17, green: 0.38, blue: 0.30) : Color(red: 0.38, green: 0.70, blue: 0.36)
            var hillX: CGFloat = -80
            var generator = SceneryRandom(seed: 11)
            while hillX < w {
                let width = 260 + generator.next() * 200
                context.fill(Path(ellipseIn: CGRect(x: hillX, y: h * 0.34, width: width, height: h * 0.2)), with: .color(hill))
                hillX += width * 0.7
            }
            context.fill(Path(CGRect(x: 0, y: h * 0.42, width: w, height: h * 0.2)), with: .color(grass))

            // Road
            context.fill(Path(CGRect(x: 0, y: h * 0.6, width: w, height: h * 0.11)), with: .color(Color(white: evening ? 0.32 : 0.45)))
            var dashes = Path()
            dashes.move(to: CGPoint(x: 0, y: h * 0.655))
            dashes.addLine(to: CGPoint(x: w, y: h * 0.655))
            context.stroke(dashes, with: .color(.white.opacity(0.85)), style: StrokeStyle(lineWidth: 4, dash: [26, 22]))

            // Sand
            context.fill(Path(CGRect(x: 0, y: h * 0.71, width: w, height: h * 0.05)), with: .color(Color(red: 0.98, green: 0.88, blue: 0.62)))

            // Sea
            let seaTop = evening ? Color(red: 0.12, green: 0.30, blue: 0.55) : Color(red: 0.25, green: 0.62, blue: 0.92)
            let seaBottom = evening ? Color(red: 0.06, green: 0.16, blue: 0.36) : Color(red: 0.10, green: 0.38, blue: 0.75)
            var sea = Path()
            sea.move(to: CGPoint(x: 0, y: h * 0.76))
            var waveX: CGFloat = 0
            while waveX < w {
                sea.addQuadCurve(to: CGPoint(x: waveX + 60, y: h * 0.76), control: CGPoint(x: waveX + 30, y: h * 0.74))
                waveX += 60
            }
            sea.addLine(to: CGPoint(x: w, y: h))
            sea.addLine(to: CGPoint(x: 0, y: h))
            sea.closeSubpath()
            context.fill(sea, with: .linearGradient(Gradient(colors: [seaTop, seaBottom]), startPoint: CGPoint(x: 0, y: h * 0.75), endPoint: CGPoint(x: 0, y: h)))
        }
        .accessibilityHidden(true)
    }
}

/// Same hills and stars every time the world opens.
private struct SceneryRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed &* 6364136223846793005 &+ 1442695040888963407 }
    mutating func next() -> CGFloat {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return CGFloat((state >> 33) % 10_000) / 10_000
    }
}
