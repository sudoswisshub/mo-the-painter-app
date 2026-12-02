import PhotosUI
import SwiftUI
import VisionKit

/// Scan My Drawing: a drawing on paper becomes a page to color in the app, with real parts
/// for the paint bucket, magic colors and color by number. A grown-up scans it (or picks a photo);
/// everything is worked out on the device, and the page is kept with the artist's drawings.
enum ScannedPages {
    static var directory: URL {
        ArtworkStore.baseDirectory.appending(path: "ScannedPages", directoryHint: .isDirectory)
    }

    static func url(for scanID: String) -> URL {
        directory.appending(path: "\(scanID).svg")
    }

    /// Scan ids are UUID strings; anything else is never used as a file name.
    static func isValidID(_ scanID: String) -> Bool {
        UUID(uuidString: scanID) != nil
    }

    static func svg(for scanID: String) -> String? {
        guard isValidID(scanID) else { return nil }
        return try? String(contentsOf: url(for: scanID), encoding: .utf8)
    }

    @discardableResult
    static func save(_ svg: String, as scanID: String) -> Bool {
        guard isValidID(scanID) else { return false }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return (try? Data(svg.utf8).write(to: url(for: scanID), options: .atomic)) != nil
    }

    /// A scanned page is put straight into the coloring web view, so one from a backup file must look
    /// exactly like what the tracer makes: only svg, rect and path elements, and no scripts, links or events.
    static func isSafe(_ svg: String) -> Bool {
        let lowered = svg.lowercased()
        for banned in ["script", "javascript:", "href", "foreignobject", "<!", "<?", "url("] where lowered.contains(banned) {
            return false
        }
        if lowered.range(of: #"\son[a-z]+\s*="#, options: .regularExpression) != nil { return false }
        let tags = lowered.matches(of: #/<\/?([a-z]+)/#).map { String($0.output.1) }
        return !tags.isEmpty && tags.allSatisfy { ["svg", "rect", "path"].contains($0) }
    }

    /// The scan a drawing's saved state points to.
    static func scanID(inState state: String?) -> String? {
        guard let data = state?.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let scan = json["scan"] as? String, isValidID(scan) else { return nil }
        return scan
    }

    /// A new, empty drawing of a scan. The scan id keeps it listed even before anything is colored.
    static func emptyState(for scanID: String) -> String {
        #"{"fills":{},"strokes":[],"scan":"\#(scanID)"}"#
    }
}

/// Turns a picture of a line drawing into a coloring page: dark marks become the outlines,
/// and every enclosed white area becomes a part that can be filled.
enum DrawingTracer {
    struct Result {
        let svg: String
        /// The outlines on white, for the drawing's first preview.
        let preview: UIImage
        let regionCount: Int
    }

    enum Failure: Error {
        case unreadable
        /// Hardly any lines, or a photo that's mostly dark.
        case noDrawing
        /// The lines don't close any shapes in.
        case noShapes
    }

    /// Long enough for detail, small enough to trace in a moment and keep the page light.
    private static let workingSize: CGFloat = 900
    private static let maxRegions = 500

    static func trace(_ image: UIImage) -> Swift.Result<Result, Failure> {
        guard let source = upright(image).cgImage else { return .failure(.unreadable) }
        let longest = CGFloat(max(source.width, source.height))
        guard longest > 0 else { return .failure(.unreadable) }
        let factor = min(1, workingSize / longest)
        let width = max(8, Int(CGFloat(source.width) * factor))
        let height = max(8, Int(CGFloat(source.height) * factor))
        let count = width * height

        // 1. Grayscale.
        var gray = [UInt8](repeating: 255, count: count)
        let drew: Bool = gray.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                          bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
                                          bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            context.setFillColor(gray: 1, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
            context.interpolationQuality = .high
            context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drew else { return .failure(.unreadable) }

        evenOutLighting(&gray, width: width, height: height)

        // 2. Lines are what's clearly darker than the paper (Otsu's threshold, kept on the dark side).
        let threshold = min(otsu(gray), 170)
        var line = [Bool](repeating: false, count: count)
        var dark = 0
        for index in 0..<count where gray[index] < threshold {
            line[index] = true
            dark += 1
        }
        guard dark > count / 400, dark < count / 2 else { return .failure(.noDrawing) }

        // 3. Crayon and marker lines have little gaps; thicken them so shapes close up.
        let radius = max(1, Int((CGFloat(max(width, height)) / 450).rounded()))
        line = dilate(line, width: width, height: height, radius: radius)

        // 4. Specks of dust aren't lines.
        removeSmallComponents(of: true, in: &line, width: width, height: height, below: max(12, count / 20_000), becoming: false)

        // 5. Every white area is a part. Slivers left between strokes join the lines.
        var labels = [Int32](repeating: -1, count: count)
        var areas: [Int] = []
        let lineMask = line
        for start in 0..<count where !lineMask[start] && labels[start] < 0 {
            let label = Int32(areas.count)
            areas.append(fill(from: start, label: label, in: &labels, where: { !lineMask[$0] }, width: width, height: height))
        }
        let minArea = max(40, count / 2500)
        var keep = areas.enumerated().filter { $0.element >= minArea }.sorted { $0.element > $1.element }.map(\.offset)
        if keep.count > maxRegions { keep = Array(keep.prefix(maxRegions)) }
        guard keep.count >= 2 else { return .failure(.noShapes) }
        var newLabel = [Int32](repeating: -1, count: areas.count)
        for (index, old) in keep.enumerated() { newLabel[old] = Int32(index) }
        for index in 0..<count {
            let old = labels[index]
            if old >= 0, newLabel[Int(old)] >= 0 {
                labels[index] = newLabel[Int(old)]
            } else {
                labels[index] = -1
                line[index] = true
            }
        }
        // Lines are traced as one more "part", drawn in black on top.
        let lineLabel = Int32(keep.count)
        for index in 0..<count where line[index] { labels[index] = lineLabel }

        // 6. Outlines of every part, simplified.
        let loops = traceLoops(labels: labels, labelCount: keep.count + 1, width: width, height: height)

        var svg = #"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 \#(width) \#(height)">"#
        svg += "\n" + ##"<rect x="0" y="0" width="\##(width)" height="\##(height)" fill="#ffffff"/>"##
        for label in 0..<keep.count {
            let d = pathData(loops[label])
            guard !d.isEmpty else { continue }
            svg += "\n" + ##"<path data-region="s\##(label + 1)" fill="#ffffff" fill-rule="evenodd" stroke="none" d="\##(d)"/>"##
        }
        svg += "\n" + ##"<path fill="#000000" fill-rule="evenodd" stroke="none" d="\##(pathData(loops[keep.count]))"/>"##
        svg += "\n</svg>\n"

        return .success(Result(svg: svg, preview: previewImage(line: line, width: width, height: height), regionCount: keep.count))
    }

    // MARK: Steps

    /// Scans and photos can carry a rotation; draw them upright first.
    private static func upright(_ image: UIImage) -> UIImage {
        guard image.imageOrientation != .up else { return image }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    /// Phone photos are lit unevenly: a shadow over half the page would otherwise read as ink.
    /// Each pixel is compared with the paper around it (a wide box blur), so only marks darker
    /// than their own surroundings count.
    private static func evenOutLighting(_ gray: inout [UInt8], width: Int, height: Int) {
        let radius = max(8, max(width, height) / 16)
        let rowLength = width + 1
        // Integral image: sums[y][x] holds the total of everything above and to the left.
        var sums = [Int](repeating: 0, count: rowLength * (height + 1))
        for y in 0..<height {
            var row = 0
            for x in 0..<width {
                row += Int(gray[y * width + x])
                sums[(y + 1) * rowLength + x + 1] = sums[y * rowLength + x + 1] + row
            }
        }
        for y in 0..<height {
            let top = max(0, y - radius), bottom = min(height, y + radius + 1)
            for x in 0..<width {
                let left = max(0, x - radius), right = min(width, x + radius + 1)
                let total = sums[bottom * rowLength + right] - sums[top * rowLength + right]
                    - sums[bottom * rowLength + left] + sums[top * rowLength + left]
                let paper = max(1, total / ((bottom - top) * (right - left)))
                let index = y * width + x
                gray[index] = UInt8(min(255, Int(gray[index]) * 255 / paper))
            }
        }
    }

    private static func otsu(_ gray: [UInt8]) -> UInt8 {
        var histogram = [Int](repeating: 0, count: 256)
        for value in gray { histogram[Int(value)] += 1 }
        let total = Double(gray.count)
        var sum = 0.0
        for level in 0..<256 { sum += Double(level * histogram[level]) }
        var sumBack = 0.0, weightBack = 0.0, best = 0.0, threshold = 128
        for level in 0..<256 {
            weightBack += Double(histogram[level])
            guard weightBack > 0 else { continue }
            let weightFore = total - weightBack
            guard weightFore > 0 else { break }
            sumBack += Double(level * histogram[level])
            let meanBack = sumBack / weightBack
            let meanFore = (sum - sumBack) / weightFore
            let between = weightBack * weightFore * (meanBack - meanFore) * (meanBack - meanFore)
            if between > best {
                best = between
                threshold = level
            }
        }
        return UInt8(min(max(threshold, 40), 220))
    }

    /// A square dilation, done as a row pass then a column pass.
    private static func dilate(_ mask: [Bool], width: Int, height: Int, radius: Int) -> [Bool] {
        var rows = [Bool](repeating: false, count: mask.count)
        for y in 0..<height {
            let row = y * width
            for x in 0..<width where mask[row + x] {
                for dx in max(0, x - radius)...min(width - 1, x + radius) { rows[row + dx] = true }
            }
        }
        var out = [Bool](repeating: false, count: mask.count)
        for y in 0..<height {
            for x in 0..<width where rows[y * width + x] {
                for dy in max(0, y - radius)...min(height - 1, y + radius) { out[dy * width + x] = true }
            }
        }
        return out
    }

    private static func removeSmallComponents(of value: Bool, in mask: inout [Bool], width: Int, height: Int, below minimum: Int, becoming replacement: Bool) {
        var seen = [Int32](repeating: -1, count: mask.count)
        let snapshot = mask
        for start in 0..<snapshot.count where snapshot[start] == value && seen[start] < 0 {
            let members = flood(from: start, label: 0, in: &seen, width: width, height: height, collect: true) { snapshot[$0] == value }.members
            if members.count < minimum {
                for index in members { mask[index] = replacement }
            }
        }
    }

    private static func fill(from start: Int, label: Int32, in labels: inout [Int32], where include: (Int) -> Bool, width: Int, height: Int) -> Int {
        flood(from: start, label: label, in: &labels, width: width, height: height, collect: false, include: include).area
    }

    /// A 4-connected flood fill from one pixel; the area, and the pixels themselves when asked for.
    private static func flood(from start: Int, label: Int32, in labels: inout [Int32], width: Int, height: Int,
                              collect: Bool, include: (Int) -> Bool) -> (area: Int, members: [Int]) {
        var stack = [start]
        var members: [Int] = []
        labels[start] = label
        var area = 0
        while let index = stack.popLast() {
            area += 1
            if collect { members.append(index) }
            let x = index % width
            let y = index / width
            if x > 0, labels[index - 1] < 0, include(index - 1) { labels[index - 1] = label; stack.append(index - 1) }
            if x < width - 1, labels[index + 1] < 0, include(index + 1) { labels[index + 1] = label; stack.append(index + 1) }
            if y > 0, labels[index - width] < 0, include(index - width) { labels[index - width] = label; stack.append(index - width) }
            if y < height - 1, labels[index + width] < 0, include(index + width) { labels[index + width] = label; stack.append(index + width) }
        }
        return (area, members)
    }

    /// Every pixel edge between two different parts, chained into closed loops per part.
    /// Vertices are pixel corners, numbered y * (width + 1) + x.
    private static func traceLoops(labels: [Int32], labelCount: Int, width: Int, height: Int) -> [[[CGPoint]]] {
        let stride = width + 1
        var edges = [[Int: [Int]]](repeating: [:], count: labelCount)
        func label(_ x: Int, _ y: Int) -> Int32 {
            guard x >= 0, y >= 0, x < width, y < height else { return -2 }
            return labels[y * width + x]
        }
        for y in 0..<height {
            for x in 0..<width {
                let own = labels[y * width + x]
                guard own >= 0 else { continue }
                let part = Int(own)
                let topLeft = y * stride + x, topRight = topLeft + 1
                let bottomLeft = topLeft + stride, bottomRight = bottomLeft + 1
                if label(x, y - 1) != own { edges[part][topLeft, default: []].append(topRight) }
                if label(x + 1, y) != own { edges[part][topRight, default: []].append(bottomRight) }
                if label(x, y + 1) != own { edges[part][bottomRight, default: []].append(bottomLeft) }
                if label(x - 1, y) != own { edges[part][bottomLeft, default: []].append(topLeft) }
            }
        }

        return edges.map { partEdges in
            var remaining = partEdges
            var loops: [[CGPoint]] = []
            for start in partEdges.keys where remaining[start] != nil {
                var loop: [CGPoint] = []
                var vertex = start
                while var outs = remaining[vertex], let next = outs.popLast() {
                    remaining[vertex] = outs.isEmpty ? nil : outs
                    loop.append(CGPoint(x: vertex % stride, y: vertex / stride))
                    vertex = next
                }
                if loop.count >= 4 { loops.append(simplify(loop)) }
            }
            return loops
        }
    }

    /// Drops points on straight runs, then smooths pixel steps with Douglas-Peucker.
    private static func simplify(_ loop: [CGPoint]) -> [CGPoint] {
        var corners: [CGPoint] = []
        let count = loop.count
        for index in 0..<count {
            let previous = loop[(index + count - 1) % count], point = loop[index], next = loop[(index + 1) % count]
            let cross = (point.x - previous.x) * (next.y - point.y) - (point.y - previous.y) * (next.x - point.x)
            if cross != 0 { corners.append(point) }
        }
        guard corners.count >= 3 else { return loop }
        let reduced = douglasPeucker(corners + [corners[0]], epsilon: 0.9)
        return reduced.count >= 4 ? Array(reduced.dropLast()) : corners
    }

    private static func douglasPeucker(_ points: [CGPoint], epsilon: CGFloat) -> [CGPoint] {
        guard points.count > 2 else { return points }
        var keep = [Bool](repeating: false, count: points.count)
        keep[0] = true
        keep[points.count - 1] = true
        var ranges = [(0, points.count - 1)]
        while let range = ranges.popLast() {
            let (first, last) = range
            guard last > first + 1 else { continue }
            let a = points[first], b = points[last]
            let dx = b.x - a.x, dy = b.y - a.y
            let length = max(sqrt(dx * dx + dy * dy), 0.0001)
            var farthest = first, distance: CGFloat = 0
            for index in (first + 1)..<last {
                let p = points[index]
                let d = abs(dy * p.x - dx * p.y + b.x * a.y - b.y * a.x) / length
                if d > distance { distance = d; farthest = index }
            }
            if distance > epsilon {
                keep[farthest] = true
                ranges.append((first, farthest))
                ranges.append((farthest, last))
            }
        }
        return points.enumerated().filter { keep[$0.offset] }.map(\.element)
    }

    private static func pathData(_ loops: [[CGPoint]]) -> String {
        var d = ""
        for loop in loops where loop.count >= 3 {
            d += "M\(Int(loop[0].x)) \(Int(loop[0].y))"
            for point in loop.dropFirst() { d += "L\(Int(point.x)) \(Int(point.y))" }
            d += "Z"
        }
        return d
    }

    private static func previewImage(line: [Bool], width: Int, height: Int) -> UIImage {
        var pixels = [UInt8](repeating: 255, count: width * height)
        for index in 0..<pixels.count where line[index] { pixels[index] = 0 }
        let image: CGImage? = pixels.withUnsafeMutableBytes { buffer in
            CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)?.makeImage()
        }
        return image.map { UIImage(cgImage: $0) } ?? UIImage()
    }
}

/// VisionKit's document camera, for scanning a drawing flat and evenly lit.
private struct DocumentScanner: UIViewControllerRepresentable {
    let onScan: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onScan: onScan) }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: VNDocumentCameraViewController, context: Context) {}

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let onScan: (UIImage?) -> Void
        init(onScan: @escaping (UIImage?) -> Void) { self.onScan = onScan }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            onScan(scan.pageCount > 0 ? scan.imageOfPage(at: 0) : nil)
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            onScan(nil)
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            onScan(nil)
        }
    }
}

/// The grown-ups area's Scan My Drawing screen: scan or pick a photo, check the result, add it to My Art.
struct ScanDrawingView: View {
    let artworkStore: ArtworkStore
    let onClose: () -> Void

    private enum Stage {
        case choosing
        case working
        case ready(DrawingTracer.Result)
        case failed(DrawingTracer.Failure)
        case added
    }

    @State private var stage = Stage.choosing
    @State private var showingScanner = false
    @State private var photo: PhotosPickerItem?
    @State private var showingPaywall = false

    var body: some View {
        NavigationStack {
            Form {
                switch stage {
                case .choosing:
                    chooseSection
                case .working:
                    Section {
                        HStack(spacing: 12) {
                            ProgressView()
                            Text("Finding the shapes in the drawing…")
                        }
                    }
                case .ready(let result):
                    Section {
                        Image(uiImage: result.preview)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 320)
                            .frame(maxWidth: .infinity)
                            .accessibilityHidden(true)
                        Text("\(result.regionCount) parts to color")
                            .foregroundStyle(.secondary)
                    } footer: {
                        Text("Lines that don't quite meet are joined up. If a shape didn't close, draw over the gap with a dark marker and scan it again.")
                    }
                    Section {
                        Button("Add to My Art") { add(result) }
                            .bold()
                        Button("Try another drawing") { stage = .choosing }
                    }
                case .failed(let failure):
                    Section {
                        Label(message(for: failure), systemImage: "exclamationmark.triangle.fill")
                    }
                    chooseSection
                case .added:
                    Section {
                        Label("Added to My Art. It's ready to color.", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Button("Scan another drawing") { stage = .choosing }
                    }
                }
            }
            .navigationTitle("Scan My Drawing")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: onClose)
                }
            }
        }
        // The scanner is in the grown-ups area, so its question has been answered already.
        .sheet(isPresented: $showingPaywall) {
            NavigationStack {
                PaywallView()
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Close") { showingPaywall = false }
                        }
                    }
            }
        }
        .fullScreenCover(isPresented: $showingScanner) {
            DocumentScanner { image in
                showingScanner = false
                if let image { process(image) }
            }
            .ignoresSafeArea()
        }
        .onChange(of: photo) { _, item in
            guard let item else { return }
            photo = nil
            stage = .working
            Task {
                let data = try? await item.loadTransferable(type: Data.self)
                if let data, let image = UIImage(data: data) {
                    process(image)
                } else {
                    stage = .failed(.unreadable)
                }
            }
        }
    }

    private var chooseSection: some View {
        Section {
            if VNDocumentCameraViewController.isSupported {
                Button {
                    showingScanner = true
                } label: {
                    Label("Scan a drawing", systemImage: "doc.viewfinder")
                }
            }
            PhotosPicker(selection: $photo, matching: .images) {
                Label("Choose a photo of a drawing", systemImage: "photo.on.rectangle")
            }
        } footer: {
            Text("Works best with dark lines on white paper, like a marker drawing. The drawing becomes a page in My Art with parts to fill. Nothing leaves this device.")
        }
    }

    private func message(for failure: DrawingTracer.Failure) -> LocalizedStringKey {
        switch failure {
        case .unreadable: "That picture couldn't be opened."
        case .noDrawing: "No drawing was found. Try dark lines on white paper, in good light."
        case .noShapes: "The lines don't close any shapes in yet. Try a drawing with closed shapes."
        }
    }

    private func process(_ image: UIImage) {
        stage = .working
        Task.detached(priority: .userInitiated) {
            let result = DrawingTracer.trace(image)
            await MainActor.run {
                switch result {
                case .success(let traced): stage = .ready(traced)
                case .failure(let failure): stage = .failed(failure)
                }
            }
        }
    }

    private func add(_ result: DrawingTracer.Result) {
        let id = UUID()
        guard ColoringAllowance.shared.take(id) else {
            showingPaywall = true
            return
        }
        let scanID = UUID().uuidString
        guard ScannedPages.save(result.svg, as: scanID) else {
            stage = .failed(.unreadable)
            return
        }
        artworkStore.setState(ScannedPages.emptyState(for: scanID), for: id, page: .scanned)
        artworkStore.setPreview(result.preview, for: id)
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        stage = .added
    }
}
