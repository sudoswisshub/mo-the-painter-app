import SwiftUI
import WebKit

/// Renders a coloring page as three stacked layers inside a web view:
/// the SVG regions (bucket fills), a pair of canvases for brush paint, and a
/// copy of the line art on top so paint always stays under the outlines.
struct SVGColoringCanvas: UIViewRepresentable {
    let page: ColoringPage
    /// A paint string from PaintEffect.paint(with:).
    let paint: String
    let stamp: StampShape
    var brushStyle: BrushStyle = .marker
    /// iPad: once Apple Pencil touches the page, fingers only move and zoom it (and still fill with the bucket).
    var pencilOnly = false
    /// Brush strokes and stamps are copied across the middle of the page.
    var mirror = false
    /// With mirror on: how each stroke is copied.
    var mirrorStyle = MirrorStyle.sides
    /// Color by number: each part shows the number of the palette color it asks for.
    var showNumbers = false
    /// What the ABC stamp spells: the artist's name, or empty for the alphabet.
    var letterText = ""
    /// Covered screens block drawing; open controls consume a canvas tap only to dismiss them.
    var inputBlocked = false
    var controlsOpen = false
    let tool: ColoringTool
    let brushSize: CGFloat
    let command: SVGColoringCommand
    let initialArtworkState: String?
    let onReadyStateChanged: (Bool) -> Void
    let onSnapshot: (UIImage?) -> Void
    let onRemoteFillsApplied: (String) -> Void
    let onArtworkStateChanged: (String) -> Void
    var onHistoryChanged: (_ canUndo: Bool, _ canRedo: Bool, _ hasArt: Bool) -> Void = { _, _, _ in }
    var onInteraction: () -> Void = { }
    var onPreview: (UIImage) -> Void = { _ in }
    var onClose: () -> Void = { }
    var onZoomChanged: (Bool) -> Void = { _ in }
    var onReplayChanged: (Bool) -> Void = { _ in }
    /// Every part of the picture was just filled for the first time this visit.
    var onPageComplete: () -> Void = { }
    /// A two-finger tap ("undo") or three-finger tap ("redo") on the page.
    var onFingerTap: (_ redo: Bool) -> Void = { _ in }
    /// Apple Pencil double-tap, with what the iPad's Pencil setting asks it to do.
    var onPencilDoubleTap: (UIPencilPreferredAction) -> Void = { _ in }
    /// Apple Pencil Pro squeeze, with what the iPad's squeeze setting asks it to do.
    var onPencilSqueeze: (UIPencilPreferredAction) -> Void = { _ in }
    /// The artist touched and held a colored spot; the paint string of the color there.
    var onColorPicked: (String) -> Void = { _ in }
    /// How many tappable parts still have no fill, out of how many.
    var onPartsLeftChanged: (_ left: Int, _ total: Int) -> Void = { _, _ in }
    /// The outlines' color, when it changes or a drawing loads with one.
    var onLineColorChanged: (String) -> Void = { _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(initialArtworkState: initialArtworkState)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.userContentController.add(context.coordinator, name: "coloring")

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.allowsLinkPreview = false
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.scrollView.delaysContentTouches = false
        #if DEBUG
        webView.isInspectable = true
        #endif

        let pencil = UIPencilInteraction()
        pencil.delegate = context.coordinator
        webView.addInteraction(pencil)

        // A trackpad or mouse pointer over the page: the page draws its own brush ring or stamp preview.
        let pointer = UIPointerInteraction(delegate: context.coordinator)
        webView.addInteraction(pointer)
        context.coordinator.pointerInteraction = pointer

        context.coordinator.webView = webView
        context.coordinator.loadedPage = page
        context.coordinator.lastCommand = command
        update(context.coordinator)
        context.coordinator.load(html(for: page))

        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let coordinator = context.coordinator
        update(coordinator)

        if coordinator.loadedPage != page {
            coordinator.prepareForReload(initialArtworkState: initialArtworkState)
            onReadyStateChanged(false)
            coordinator.load(html(for: page))
            coordinator.loadedPage = page
            coordinator.lastCommand = command
            return
        }

        if coordinator.lastCommand != command {
            coordinator.lastCommand = command
            coordinator.apply(command)
        }
    }

    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "coloring")
    }

    private func update(_ coordinator: Coordinator) {
        coordinator.onReadyStateChanged = onReadyStateChanged
        coordinator.onSnapshot = onSnapshot
        coordinator.onRemoteFillsApplied = onRemoteFillsApplied
        coordinator.onArtworkStateChanged = onArtworkStateChanged
        coordinator.onHistoryChanged = onHistoryChanged
        coordinator.onInteraction = onInteraction
        coordinator.onPreview = onPreview
        coordinator.onClose = onClose
        coordinator.onZoomChanged = onZoomChanged
        coordinator.onReplayChanged = onReplayChanged
        coordinator.onFingerTap = onFingerTap
        coordinator.onPageComplete = onPageComplete
        coordinator.onPencilDoubleTap = onPencilDoubleTap
        coordinator.onPencilSqueeze = onPencilSqueeze
        coordinator.onColorPicked = onColorPicked
        coordinator.onPartsLeftChanged = onPartsLeftChanged
        coordinator.onLineColorChanged = onLineColorChanged
        coordinator.applyState(paint: paint, tool: tool, brushSize: brushSize, stamp: stamp, brush: brushStyle, pencilOnly: pencilOnly, mirror: mirror ? mirrorStyle.rawValue : "off", numbers: showNumbers, letters: letterText, interactionMode: inputBlocked ? "blocked" : (controlsOpen ? "dismiss" : "draw"))
    }

    private func html(for page: ColoringPage) -> String {
        // Keep a name drawing's letter shapes when a grown-up later changes the artist's name.
        // Only My Name reads the saved drawing here; parsing every drawing's strokes just to open its page
        // held up big drawings for nothing.
        let savedName = page == .myName
            ? initialArtworkState.flatMap { try? JSONSerialization.jsonObject(with: Data($0.utf8)) as? [String: Any] }?["name"] as? String
            : nil
        let name = page == .myName ? String((savedName ?? PictureSignature.name).prefix(40)) : nil
        let scanID = page == .scanned ? ScannedPages.scanID(inState: initialArtworkState) : nil
        let scanSVG = scanID.flatMap(ScannedPages.svg(for:))
        let svg = scanSVG ?? name.map { NamePage.svg(for: $0) } ?? ((try? loadSVG(for: page)) ?? fallbackSVG)

        return """
        <!doctype html>
        <html>
        <head>
          <meta charset="utf-8">
          <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
          <style>
        \(CanvasResources.css)
          </style>
        </head>
        <body>
          <main id="stage"><div id="layers">\(svg)<canvas id="paint"></canvas><canvas id="live"></canvas></div><div id="hover"></div><div id="pick"></div></main>
          <script>const CANVAS_CONFIG = { name: \(name?.javaScriptStringLiteral ?? "null"), scan: \(scanID?.javaScriptStringLiteral ?? "null") };</script>
          <script>
        \(CanvasResources.javaScript)
          </script>
        </body>
        </html>
        """
    }

    private func loadSVG(for page: ColoringPage) throws -> String {
        guard let svg = page.svgSource() else { throw CocoaError(.fileNoSuchFile) }
        return svg
    }

    private var fallbackSVG: String {
        """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 700 500">
          <rect width="700" height="500" fill="#ffffff"/>
          <circle data-region="fallback" cx="350" cy="250" r="150" fill="#ffffff" stroke="#111111" stroke-width="8"/>
        </svg>
        """
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler, UIPencilInteractionDelegate, UIPointerInteractionDelegate {
        weak var webView: WKWebView?
        weak var pointerInteraction: UIPointerInteraction?
        /// The tool in use, for the pointer: hidden for tools whose size the page previews, normal for the bucket.
        private var pointerTool: ColoringTool = .bucket
        var loadedPage: ColoringPage?
        var lastCommand = SVGColoringCommand.none
        var isReady = false
        var initialArtworkState: String?
        /// The newest state the page reported, used to restore the drawing if WebKit's process dies.
        private var latestArtworkState: String?
        private var html: String?
        var onReadyStateChanged: (Bool) -> Void = { _ in }
        var onSnapshot: (UIImage?) -> Void = { _ in }
        var onRemoteFillsApplied: (String) -> Void = { _ in }
        var onArtworkStateChanged: (String) -> Void = { _ in }
        var onHistoryChanged: (Bool, Bool, Bool) -> Void = { _, _, _ in }
        var onInteraction: () -> Void = { }
        var onPreview: (UIImage) -> Void = { _ in }
        var onClose: () -> Void = { }
        var onZoomChanged: (Bool) -> Void = { _ in }
        var onReplayChanged: (Bool) -> Void = { _ in }
        var onFingerTap: (Bool) -> Void = { _ in }
        var onPageComplete: () -> Void = { }
        var onPencilDoubleTap: (UIPencilPreferredAction) -> Void = { _ in }
        var onPencilSqueeze: (UIPencilPreferredAction) -> Void = { _ in }
        var onColorPicked: (String) -> Void = { _ in }
        var onPartsLeftChanged: (Int, Int) -> Void = { _, _ in }
        var onLineColorChanged: (String) -> Void = { _ in }

        private var desiredStateScript: String?
        private var appliedStateScript: String?
        private var resignObservers: [NSObjectProtocol] = []
        private var previewsInFlight = 0
        private var closeWhenPreviewsFinish = false
        private var isClosing = false
        private var snapshotRequest: UUID?
        private var renderGeneration = 0
        private var previewSerial = 0
        private var lastAppliedPreviewSerial = 0
        private var guideCaptures: Set<UUID> = []

        init(initialArtworkState: String?) {
            self.initialArtworkState = initialArtworkState
            self.latestArtworkState = initialArtworkState
            super.init()

            // With several windows, one can go to the background while the app stays active,
            // so a window stepping back saves too, not only the whole app.
            resignObservers = [UIApplication.willResignActiveNotification, UIScene.willDeactivateNotification].map { name in
                NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                    self?.flushArtworkState()
                }
            }
        }

        deinit {
            resignObservers.forEach(NotificationCenter.default.removeObserver)
        }

        func prepareForReload(initialArtworkState: String?) {
            renderGeneration += 1
            guideCaptures.removeAll()
            isReady = false
            snapshotRequest = nil
            appliedStateScript = nil
            self.initialArtworkState = initialArtworkState
            latestArtworkState = initialArtworkState
        }

        func load(_ html: String) {
            self.html = html
            webView?.loadHTMLString(html, baseURL: Bundle.main.resourceURL)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            markReady()
        }

        func pencilInteractionDidTap(_ interaction: UIPencilInteraction) {
            guard isReady else { return }
            onPencilDoubleTap(UIPencilInteraction.preferredTapAction)
        }

        /// Apple Pencil Pro: a squeeze acts once, when it is let go, with the action set for squeezing.
        @available(iOS 17.5, *)
        func pencilInteraction(_ interaction: UIPencilInteraction, didReceiveSqueeze squeeze: UIPencilInteraction.Squeeze) {
            guard isReady, squeeze.phase == .ended else { return }
            onPencilSqueeze(UIPencilInteraction.preferredSqueezeAction)
        }

        /// iPadOS can kill the web content process under memory pressure, leaving a blank page.
        /// Reload it with the last saved drawing; only the undo history is lost.
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            // Every state the page reported is already stored, so there is nothing to restore; just leave.
            if isClosing {
                finishClosing()
                return
            }
            guard let html else { return }
            prepareForReload(initialArtworkState: latestArtworkState)
            onReadyStateChanged(false)
            onHistoryChanged(false, false, false)
            onZoomChanged(false)
            onReplayChanged(false)
            load(html)
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let payload = message.body as? [String: Any], let kind = payload["kind"] as? String else {
                return
            }

            switch kind {
            case "ready":
                markReady()
            case "state":
                if let value = payload["value"] as? String {
                    latestArtworkState = value
                    onArtworkStateChanged(value)
                    if payload["preview"] as? Bool ?? true {
                        takePreview(of: (payload["art"] as? [Double]).flatMap(CGRect.init(artRect:)))
                    }
                }
            case "replay":
                onReplayChanged(payload["playing"] as? Bool ?? false)
            case "zoom":
                onZoomChanged(payload["zoomed"] as? Bool ?? false)
            case "log":
                #if DEBUG
                NSLog("[SVGColoringCanvas] %@", payload["message"] as? String ?? "")
                #endif
            case "history":
                onHistoryChanged(
                    payload["canUndo"] as? Bool ?? false,
                    payload["canRedo"] as? Bool ?? false,
                    payload["hasArt"] as? Bool ?? false
                )
                onPartsLeftChanged(payload["partsLeft"] as? Int ?? 0, payload["parts"] as? Int ?? 0)
            case "lines":
                if let color = payload["color"] as? String { onLineColorChanged(color) }
            case "interaction":
                onInteraction()
            case "complete":
                onPageComplete()
            case "gesture":
                onFingerTap(payload["name"] as? String == "redo")
            case "pick":
                if let paint = payload["paint"] as? String {
                    onColorPicked(paint)
                }
            case "announce":
                if let text = payload["text"] as? String {
                    MainActor.assumeIsolated {
                        UIAccessibility.post(notification: .announcement, argument: text)
                    }
                }
            case "say":
                if let text = payload["text"] as? String {
                    MainActor.assumeIsolated { ColorSpeaker.shared.say(text) }
                }
            case "sound":
                let name = payload["name"] as? String
                let paint = payload["paint"] as? String
                MainActor.assumeIsolated {
                    PaintHaptics.tap(stamp: name == "stamp")
                    if name == "stamp" {
                        SoundEffects.shared.play(.stamp)
                    } else if let paint {
                        SoundEffects.shared.play(.note(SoundEffects.noteIndex(forPaint: paint)))
                    } else {
                        SoundEffects.shared.play(.fill)
                    }
                }
            default:
                break
            }
        }

        /// Pushes the tool state to the page only when it actually changed, so SwiftUI
        /// re-renders don't turn into a JavaScript round trip each time.
        func pointerInteraction(_ interaction: UIPointerInteraction, styleFor region: UIPointerRegion) -> UIPointerStyle? {
            pointerTool == .bucket ? nil : .hidden()
        }

        func applyState(paint: String, tool: ColoringTool, brushSize: CGFloat, stamp: StampShape, brush: BrushStyle, pencilOnly: Bool, mirror: String, numbers: Bool, letters: String, interactionMode: String) {
            if pointerTool != tool {
                pointerTool = tool
                pointerInteraction?.invalidate()
            }
            desiredStateScript = "setInputMode('\(interactionMode)'); setState('\(paint)', '\(tool.rawValue)', \(brushSize), '\(stamp.rawValue)', '\(brush.rawValue)', \(pencilOnly), '\(mirror)'); setNumbers(\(numbers)); setLetters(\(Self.javaScriptString(letters))); setBoldLines(\(UserDefaults.standard.bool(forKey: "ColorBuddySwift.boldLines")));"
            sendStateIfNeeded()
        }

        /// Words for the page's VoiceOver labels, in the device's language, and the palette's color names by hex.
        @MainActor
        static let accessibilityText: String = {
            var names: [String: String] = [:]
            for swatch in ColoringView.palette { names[swatch.color.hexString] = swatch.name }
            names["rainbow"] = PaintEffect.rainbow.title
            let text: [String: Any] = [
                "part": String(localized: "Part"),
                "empty": String(localized: "Not colored"),
                "colored": String(localized: "Colored"),
                "names": names,
            ]
            guard let data = try? JSONSerialization.data(withJSONObject: text),
                  let json = String(data: data, encoding: .utf8) else { return "{}" }
            return json
        }()

        /// A string as a JavaScript literal (JSON quoting is valid JavaScript), safe for any name.
        static func javaScriptString(_ text: String) -> String {
            guard let data = try? JSONEncoder().encode(text), let literal = String(data: data, encoding: .utf8) else { return "''" }
            return literal
        }

        func apply(_ command: SVGColoringCommand) {
            guard isReady else { return }

            let script: String
            switch command {
            case .none:
                return
            case .undo:
                script = "undo();"
            case .redo:
                script = "redo();"
            case .reset:
                script = "startOver();"
            case .zoomOut:
                script = "zoomOut();"
            case .zoomIn:
                script = "zoomStep(1.5);"
            case .zoomOutStep:
                script = "zoomStep(1 / 1.5);"
            case .showMissing:
                script = "showMissing();"
            case .magicFill:
                script = "magicFill();"
            case .lineColor(_, let hex):
                script = "setLineColor('\(hex)', true);"
            case .remoteFills(_, let json):
                // Anything the page posted before this ran arrives before the completion, so states
                // reported after it include these fills.
                webView?.evaluateJavaScript("remoteFills(\(json));") { [weak self] _, error in
                    if error == nil { self?.onRemoteFillsApplied(json) }
                }
                return
            case .replay:
                script = "replay();"
            case .stopReplay:
                script = "endReplay();"
            case .save:
                let request = UUID()
                snapshotRequest = request
                // Zoom back out first so the saved picture is the whole page, then crop to the artwork.
                webView?.callAsyncJavaScript("await prepareForSnapshot(); flushState(); return artRect();", in: nil, in: .page) { [weak self] result in
                    guard let self, snapshotRequest == request else { return }
                    guard case .success(let value) = result else {
                        finishSnapshot(nil, request: request)
                        return
                    }
                    takeSnapshot(of: (value as? [Double]).flatMap(CGRect.init(artRect:)), request: request)
                }
                // WebKit can stop answering under memory pressure; Done must become usable again.
                DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
                    self?.finishSnapshot(nil, request: request)
                }
                return
            case .close:
                guard !isClosing else { return }
                isClosing = true
                // The pending state message (and the preview it starts) is delivered before this completion,
                // so leaving only once that preview lands keeps the library thumbnail current.
                webView?.callAsyncJavaScript("await prepareForSnapshot(); flushState();", in: nil, in: .page) { [weak self] _ in
                    self?.closeWhenPreviewsFinish = true
                    self?.closeIfIdle()
                }
                // Never leave an artist stuck on this screen if the page stops answering.
                DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [weak self] in
                    self?.finishClosing()
                }
                return
            }

            webView?.evaluateJavaScript(script)
        }

        private func markReady() {
            guard !isReady else { return }
            isReady = true
            // These labels are fixed for this document. Tool and size changes should not
            // relabel every SVG region before the next Pencil mark can begin.
            webView?.evaluateJavaScript("setAccessibilityText(\(Self.accessibilityText));")
            onReadyStateChanged(true)
            sendStateIfNeeded()
            applyInitialArtworkState()
        }

        private func sendStateIfNeeded() {
            guard isReady, let desiredStateScript, desiredStateScript != appliedStateScript else { return }
            appliedStateScript = desiredStateScript
            webView?.evaluateJavaScript(desiredStateScript)
        }

        private func flushArtworkState() {
            guard isReady else { return }
            webView?.evaluateJavaScript("requestArtworkFlush();")
        }

        /// Hide transient guides for every capture, including ones created after it begins.
        private func withoutGuides(_ snapshot: @escaping (Int?, @escaping () -> Void) -> Void) {
            let generation = renderGeneration
            guard let webView else {
                snapshot(generation) { }
                return
            }
            let capture = UUID()
            guideCaptures.insert(capture)
            let finish: () -> Void = { [weak self, weak webView] in
                guard let self, guideCaptures.remove(capture) != nil,
                      renderGeneration == generation else { return }
                webView?.evaluateJavaScript("setSnapshotGuidesHidden(false);")
            }
            // A stalled snapshot must not leave number labels and hover guides hidden forever.
            DispatchQueue.main.asyncAfter(deadline: .now() + 10, execute: finish)
            webView.evaluateJavaScript("setSnapshotGuidesHidden(true);") { [weak self] _, error in
                let canCapture = error == nil && self?.renderGeneration == generation
                    && self?.guideCaptures.contains(capture) == true
                snapshot(canCapture ? generation : nil, finish)
            }
        }

        private func finishSnapshot(_ image: UIImage?, request: UUID) {
            guard snapshotRequest == request else { return }
            snapshotRequest = nil
            onSnapshot(image)
        }

        private func takeSnapshot(of artRect: CGRect?, request: UUID) {
            guard webView != nil else {
                finishSnapshot(nil, request: request)
                return
            }
            withoutGuides { [weak self] generation, done in
                guard let self else { done(); return }
                takeSnapshotNow(of: artRect, request: request, generation: generation, done: done)
            }
        }

        private func takeSnapshotNow(of artRect: CGRect?, request: UUID, generation: Int?, done: @escaping () -> Void) {
            guard let generation, let webView, generation == renderGeneration, snapshotRequest == request else {
                finishSnapshot(nil, request: request)
                done()
                return
            }

            let configuration = WKSnapshotConfiguration()
            configuration.afterScreenUpdates = true
            // A small white border around the drawing instead of the stage's empty margins.
            if let rect = artRect?.insetBy(dx: -24, dy: -24).intersection(webView.bounds), !rect.isEmpty {
                configuration.rect = rect
            }
            webView.takeSnapshot(with: configuration) { [weak self] image, _ in
                done()
                self?.finishSnapshot(image, request: request)
            }
        }

        private func takePreview(of artRect: CGRect?) {
            guard let webView else { return }
            previewsInFlight += 1
            previewSerial += 1
            let serial = previewSerial
            let generation = renderGeneration
            webView.evaluateJavaScript("previewCanCapture();") { [weak self] value, error in
                guard let self else { return }
                guard generation == renderGeneration, error == nil, value as? Bool == true else {
                    previewsInFlight -= 1
                    closeIfIdle()
                    return
                }
                withoutGuides { [weak self] generation, done in
                    guard let self else { done(); return }
                    takePreviewNow(of: artRect, generation: generation, serial: serial, done: done)
                }
            }
        }

        private func takePreviewNow(of artRect: CGRect?, generation: Int?, serial: Int, done: @escaping () -> Void) {
            guard let generation, let webView, generation == renderGeneration else {
                previewsInFlight -= 1
                done()
                closeIfIdle()
                return
            }

            let configuration = WKSnapshotConfiguration()
            configuration.afterScreenUpdates = true
            if let rect = artRect?.intersection(webView.bounds), !rect.isEmpty {
                configuration.rect = rect
            }
            configuration.snapshotWidth = 320
            webView.takeSnapshot(with: configuration) { [weak self] image, _ in
                done()
                guard let self else { return }
                previewsInFlight -= 1
                if generation == renderGeneration, serial > lastAppliedPreviewSerial, let image {
                    lastAppliedPreviewSerial = serial
                    onPreview(image)
                }
                closeIfIdle()
            }
        }

        private func closeIfIdle() {
            guard closeWhenPreviewsFinish, previewsInFlight == 0 else { return }
            finishClosing()
        }

        /// Leaves exactly once, whether the page finished saving or the fallback timer fired first.
        private func finishClosing() {
            guard isClosing else { return }
            isClosing = false
            closeWhenPreviewsFinish = false
            onClose()
        }

        private func applyInitialArtworkState() {
            guard isReady, let initialArtworkState, !initialArtworkState.isEmpty else { return }
            self.initialArtworkState = nil
            webView?.evaluateJavaScript("importArtworkState(\(initialArtworkState.javaScriptStringLiteral));")
        }
    }
}

private extension CGRect {
    init?(artRect values: [Double]) {
        guard values.count == 4, values[2] > 0, values[3] > 0 else { return nil }
        self.init(x: values[0], y: values[1], width: values[2], height: values[3])
    }
}

private extension String {
    var javaScriptStringLiteral: String {
        guard
            let data = try? JSONSerialization.data(withJSONObject: self, options: .fragmentsAllowed),
            let literal = String(data: data, encoding: .utf8)
        else {
            return "null"
        }

        return literal
    }
}

/// The canvas page's stylesheet and script, kept as bundled files (Canvas/canvas.css and Canvas/canvas.js)
/// so they can be linted and tested with Node outside the app.
enum CanvasResources {
    static let css = load("canvas", "css")
    static let javaScript = load("canvas", "js")

    private static func load(_ name: String, _ ext: String) -> String {
        guard
            let url = Bundle.main.url(forResource: name, withExtension: ext),
            let text = try? String(contentsOf: url, encoding: .utf8)
        else {
            assertionFailure("Missing bundled \(name).\(ext)")
            return ""
        }
        return text
    }
}
