import SwiftUI
import WebKit

/// A page's blank line art for the library. Pages ship with a pre-rendered thumbnail in the asset catalog
/// (Tools/ColoringPages/thumbnails.py); a page without one is rendered once through a web view and cached.
struct SVGThumbnailView: View {
    let page: ColoringPage

    var body: some View {
        if let image = UIImage(named: "thumbnail-\(page.rawValue)") ?? SVGThumbnailCache.image(for: page) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
        } else {
            // A new name for My Name is a new picture to render.
            SVGThumbnailWebView(page: page)
                .id(page.thumbnailKey)
        }
    }
}

/// Rendered thumbnails, kept in memory and in Caches so later launches never spin up a web view for them.
/// Files are keyed by the app build, so updated SVGs are rendered again after an update.
private enum SVGThumbnailCache {
    private static let images = NSCache<NSString, UIImage>()
    private static let io = DispatchQueue(label: "ColorBuddySwift.thumbnailCache", qos: .utility)

    private static let directory: URL = {
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        return URL.cachesDirectory
            .appending(path: "Thumbnails", directoryHint: .isDirectory)
            .appending(path: "\(version)-\(build)", directoryHint: .isDirectory)
    }()

    static func image(for page: ColoringPage) -> UIImage? {
        let key = page.thumbnailKey as NSString
        if let image = images.object(forKey: key) {
            return image
        }
        guard let image = UIImage(contentsOfFile: fileURL(for: page).path) else { return nil }
        images.setObject(image, forKey: key)
        return image
    }

    static func store(_ image: UIImage, for page: ColoringPage) {
        images.setObject(image, forKey: page.thumbnailKey as NSString)
        let url = fileURL(for: page)
        io.async {
            guard let data = image.pngData() else { return }
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? data.write(to: url, options: .atomic)
        }
    }

    private static func fileURL(for page: ColoringPage) -> URL {
        directory.appending(path: "\(page.thumbnailKey).png")
    }
}

private struct SVGThumbnailWebView: UIViewRepresentable {
    let page: ColoringPage

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView(frame: .zero)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.isUserInteractionEnabled = false
        load(into: webView, coordinator: context.coordinator)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        // The library re-renders whenever a preview or state changes; only reload when the page itself changes.
        guard context.coordinator.loadedPage != page else { return }
        load(into: webView, coordinator: context.coordinator)
    }

    private func load(into webView: WKWebView, coordinator: Coordinator) {
        coordinator.loadedPage = page
        webView.loadHTMLString(html, baseURL: Bundle.main.resourceURL)
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var loadedPage: ColoringPage?

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            guard let page = loadedPage else { return }

            // didFinish can arrive before the SVG is painted; wait two frames so the snapshot isn't blank.
            webView.callAsyncJavaScript(
                "await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)));",
                in: nil,
                in: .page
            ) { [weak webView, weak self] _ in
                guard let webView, self?.loadedPage == page, !webView.bounds.isEmpty else { return }

                let configuration = WKSnapshotConfiguration()
                configuration.afterScreenUpdates = true
                webView.takeSnapshot(with: configuration) { [weak self] image, _ in
                    guard let image, image.size.width > 0, self?.loadedPage == page else { return }
                    SVGThumbnailCache.store(image, for: page)
                }
            }
        }
    }

    private var html: String {
        let svg = (try? loadSVG()) ?? fallbackSVG

        return """
        <!doctype html>
        <html>
        <head>
          <meta name="viewport" content="width=device-width, initial-scale=1">
          <style>
            html, body {
              width: 100%;
              height: 100%;
              margin: 0;
              overflow: hidden;
              background: white;
            }

            body {
              display: flex;
              align-items: center;
              justify-content: center;
            }

            svg {
              width: 92%;
              height: 92%;
              display: block;
            }
          </style>
        </head>
        <body>\(svg)</body>
        </html>
        """
    }

    private func loadSVG() throws -> String {
        guard let svg = page.svgSource() else { throw CocoaError(.fileNoSuchFile) }
        return svg
    }

    private var fallbackSVG: String {
        """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 700 500">
          <circle cx="350" cy="250" r="150" fill="#ffffff" stroke="#111111" stroke-width="8"/>
        </svg>
        """
    }
}
