import SwiftUI

/// Every picture with a switch, grouped like the library. Off hides it everywhere a child can find pages.
struct ChoosePicturesView: View {
    @AppStorage(HiddenPages.key) private var hiddenRaw = ""

    private var hidden: Set<ColoringPage> { HiddenPages.pages(from: hiddenRaw) }

    /// A switch for one page. `hidden` is the list the screen already worked out for this pass,
    /// so two hundred rows don't each read and split the stored list again.
    private func binding(for page: ColoringPage, hidden: Set<ColoringPage>) -> Binding<Bool> {
        Binding(
            get: { !hidden.contains(page) },
            set: { shown in
                var pages = HiddenPages.pages(from: hiddenRaw)
                if shown { pages.remove(page) } else { pages.insert(page) }
                hiddenRaw = HiddenPages.raw(for: pages)
            }
        )
    }

    var body: some View {
        let hidden = self.hidden
        List {
            if !hidden.isEmpty {
                Section {
                    Button("Show All Pictures") { hiddenRaw = "" }
                } footer: {
                    Text("\(hidden.count) hidden")
                }
            }
            ForEach(ColoringCategory.allCases) { category in
                let pages = category.pages.filter { $0 != .blank }
                if !pages.isEmpty {
                    let allShown = pages.allSatisfy { !hidden.contains($0) }
                    Section {
                        ForEach(pages) { page in
                            Toggle(isOn: binding(for: page, hidden: hidden)) {
                                HStack(spacing: 14) {
                                    SVGThumbnailView(page: page)
                                        .frame(width: 44, height: 44)
                                        .opacity(hidden.contains(page) ? 0.4 : 1)
                                    Text(page.title)
                                }
                            }
                        }
                    } header: {
                        HStack {
                            Text(category.title)
                            Spacer()
                            // One tap hides or shows the whole group.
                            Button {
                                var pagesHidden = hidden
                                if allShown { pages.forEach { pagesHidden.insert($0) } } else { pages.forEach { pagesHidden.remove($0) } }
                                hiddenRaw = HiddenPages.raw(for: pagesHidden)
                            } label: {
                                if allShown { Text("Hide all") } else { Text("Show all") }
                            }
                            .textCase(nil)
                        }
                    }
                }
            }
        }
        .navigationTitle("Choose Pictures")
        .navigationBarTitleDisplayMode(.inline)
    }
}
