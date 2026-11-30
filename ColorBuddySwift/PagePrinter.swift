import SwiftUI
import WebKit

/// Prints a page's blank outline on paper, as a vector PDF so the lines stay sharp at any size.
/// The SVG is laid out in an off-screen web view the size of a sheet of paper, turned into a PDF,
/// and handed to the system print sheet.
@MainActor
final class PagePrinter: NSObject, WKNavigationDelegate {
    static let shared = PagePrinter()

    /// US Letter in points; the print sheet scales it to A4 and other paper sizes.
    private static let paper = CGSize(width: 612, height: 792)

    private var webView: WKWebView?
    private var page: ColoringPage?

    func print(_ page: ColoringPage) {
        guard webView == nil,
              let svg = page.svgSource(),
              let window = UIApplication.shared.connectedScenes
                  .compactMap({ ($0 as? UIWindowScene)?.keyWindow })
                  .first
        else { return }

        // In the window but off screen: WebKit only lays out and draws views that are in one.
        let webView = WKWebView(frame: CGRect(origin: CGPoint(x: -Self.paper.width * 2, y: 0), size: Self.paper))
        webView.navigationDelegate = self
        webView.isUserInteractionEnabled = false
        window.addSubview(webView)
        self.webView = webView
        self.page = page
        // A failed WebKit load must not leave the singleton busy for the rest of the app session.
        DispatchQueue.main.asyncAfter(deadline: .now() + 15) { [weak self, weak webView] in
            guard let self, let webView, self.webView === webView else { return }
            finish()
        }

        // Half-inch margins; the picture is centered in what's left (the SVG's own "meet" fit).
        let html = """
        <!doctype html><html><head><meta name="viewport" content="width=\(Int(Self.paper.width))">
        <style>html,body{margin:0;background:#fff}
        svg{position:absolute;left:36px;top:36px;width:\(Int(Self.paper.width) - 72)px;height:\(Int(Self.paper.height) - 72)px}</style>
        </head><body>\(svg)</body></html>
        """
        webView.loadHTMLString(html, baseURL: nil)
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        let configuration = WKPDFConfiguration()
        configuration.rect = CGRect(origin: .zero, size: Self.paper)
        webView.createPDF(configuration: configuration) { [weak self] result in
            guard let self, self.webView === webView else { return }
            let title = page?.title ?? ""
            finish()
            guard case .success(let data) = result else { return }

            let info = UIPrintInfo.printInfo()
            info.jobName = title
            info.outputType = .grayscale
            let controller = UIPrintInteractionController.shared
            controller.printInfo = info
            controller.printingItem = data
            controller.present(animated: true)
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        guard self.webView === webView else { return }
        finish()
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        guard self.webView === webView else { return }
        finish()
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        guard self.webView === webView else { return }
        finish()
    }

    private func finish() {
        webView?.removeFromSuperview()
        webView = nil
        page = nil
    }
}

/// The grown-ups' list of pages to print, with each page's outline.
struct PrintPagesView: View {
    @State private var searchText = ""

    /// Every page but the blank one, in name order, narrowed by the search field.
    /// Names are matched in the iPad's language, ignoring case and accents.
    private var pages: [ColoringPage] {
        let all = ColoringPage.allCases.filter { $0 != .blank && $0.isAvailable }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return all }
        // The same matching as Find a Picture, so "ñ" and "n" or "ß" and "ss" behave alike in both places.
        return all.filter { $0.title.localizedStandardContains(query) }
    }

    var body: some View {
        List {
            Section {
                ForEach(pages) { page in
                    Button {
                        PagePrinter.shared.print(page)
                    } label: {
                        HStack(spacing: 14) {
                            SVGThumbnailView(page: page)
                                .frame(width: 56, height: 56)
                            Text(page.title)
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "printer")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityLabel(Text("Print \(page.title)"))
                }
            } footer: {
                if !pages.isEmpty {
                    Text("Prints the page's outline, ready to color with crayons.")
                }
            }
        }
        .searchable(text: $searchText, prompt: Text("Search pages"))
        .overlay {
            if pages.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .navigationTitle("Print a Page")
        .navigationBarTitleDisplayMode(.inline)
    }
}
