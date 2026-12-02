import SwiftUI

/// Find a picture by name, for those who can read and for grown-ups looking for "unicorn".
/// Names (and group names, so "food" finds every food page) are matched in the device's language,
/// ignoring case and accents. Pages a grown-up hid don't show up.
struct PageSearchView: View {
    let artworkStore: ArtworkStore
    let onPick: (ColoringPage) -> Void
    let onClose: () -> Void

    @State private var query = ""
    @FocusState private var fieldFocused: Bool
    @AppStorage(HiddenPages.key) private var hiddenRaw = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let columns = [GridItem(.adaptive(minimum: 120, maximum: 160), spacing: 18)]

    private var results: [ColoringPage] {
        let hidden = HiddenPages.pages(from: hiddenRaw)
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        // Each page's group name, built once per search rather than once per page.
        var categoryTitles: [ColoringPage: String] = [:]
        if !text.isEmpty {
            for category in ColoringCategory.allCases {
                let title = category.title
                for page in category.pages where categoryTitles[page] == nil {
                    categoryTitles[page] = title
                }
            }
        }
        return ColoringPage.allCases
            .filter { !hidden.contains($0) && $0.isAvailable }
            .filter { page in
                guard !text.isEmpty else { return true }
                return page.title.localizedStandardContains(text) || (categoryTitles[page]?.localizedStandardContains(text) ?? false)
            }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    var body: some View {
        // Worked out once per change, not once for the field, the grid and the empty state.
        let found = results
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Color.appLavender)
                    // The field stays white in Dark Mode, so its text, placeholder and clear button have fixed colors.
                    TextField("Find a picture", text: $query, prompt: Text("Find a picture").foregroundStyle(.black.opacity(0.55)))
                        .foregroundStyle(.black)
                        .font(.system(.title3, design: .rounded).weight(.semibold))
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.search)
                        .focused($fieldFocused)
                        .onSubmit {
                            if found.count == 1, let page = found.first { onPick(page) }
                        }
                    if !query.isEmpty {
                        Button {
                            query = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.black.opacity(0.55))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Clear")
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(.horizontal, 16)
                .frame(height: 52)
                .background(.white, in: Capsule())
                .animation(.spring(duration: 0.25), value: query.isEmpty)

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
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 12)

            ScrollView {
                LazyVGrid(columns: columns, spacing: 22) {
                    ForEach(found) { page in
                        Button {
                            onPick(page)
                        } label: {
                            VStack(spacing: 8) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(.white)
                                        .shadow(color: .black.opacity(0.18), radius: 5, y: 4)
                                    if let preview = artworkStore.latestPreview(for: page) {
                                        Image(uiImage: preview)
                                            .resizable()
                                            .scaledToFit()
                                            .padding(10)
                                    } else {
                                        SVGThumbnailView(page: page)
                                            .padding(10)
                                    }
                                }
                                .aspectRatio(0.82, contentMode: .fit)
                                Text(page.title)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                            }
                        }
                        .buttonStyle(SquishButtonStyle())
                        .hoverEffect(.lift)
                        .accessibilityLabel(page.title)
                        // Pictures pop in and out as the search changes, and the rest slide into place.
                        .transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
                    }
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: found)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.immediately)
            .overlay {
                if found.isEmpty {
                    ContentUnavailableView.search(text: query)
                        .foregroundStyle(.white)
                }
            }
        }
        .background(Evening.backdrop.ignoresSafeArea())
        .onAppear { fieldFocused = true }
    }
}
