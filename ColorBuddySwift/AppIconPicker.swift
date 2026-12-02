import SwiftUI

/// The app icon's choices. Santa is the main icon; each of the others is an alternate icon in the asset catalog
/// (listed in the ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES build setting), made by Tools/AppIcons/variants.py.
enum AppIconChoice: String, CaseIterable, Identifiable {
    case santa = "AppIcon"
    case lavender = "AppIconLavender"
    case pink = "AppIconPink"
    case mint = "AppIconMint"
    case sunny = "AppIconSunny"
    case sky = "AppIconSky"
    case night = "AppIconNight"

    var id: String { rawValue }

    /// The name the system knows it by; nil is the main icon.
    var alternateName: String? { self == .santa ? nil : rawValue }

    var title: String {
        switch self {
        case .lavender: String(localized: "Lavender")
        case .pink: String(localized: "Pink")
        case .mint: String(localized: "Mint")
        case .sunny: String(localized: "Sunny")
        case .sky: String(localized: "Sky")
        case .night: String(localized: "Night")
        case .santa: String(localized: "Santa")
        }
    }

    static var current: AppIconChoice {
        allCases.first { $0.alternateName == UIApplication.shared.alternateIconName } ?? .santa
    }
}

/// A row of the icon colors; tapping one asks the system to switch (it confirms with its own alert).
struct AppIconPicker: View {
    @State private var selected = AppIconChoice.current

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 16) {
                ForEach(AppIconChoice.allCases) { choice in
                    Button {
                        choose(choice)
                    } label: {
                        VStack(spacing: 6) {
                            Image("\(choice.rawValue)Preview")
                                .resizable()
                                .frame(width: 60, height: 60)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(selected == choice ? Color.accentColor : .clear, lineWidth: 3)
                                        .padding(-5)
                                }
                            Text(choice.title)
                                .font(.caption)
                                .foregroundStyle(selected == choice ? .primary : .secondary)
                        }
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(choice.title))
                    .accessibilityAddTraits(selected == choice ? .isSelected : [])
                }
            }
            .padding(.horizontal, 4)
        }
        .scrollIndicators(.hidden)
    }

    private func choose(_ choice: AppIconChoice) {
        guard choice != selected else { return }
        let previous = selected
        selected = choice
        UIApplication.shared.setAlternateIconName(choice.alternateName) { error in
            if error != nil {
                Task { @MainActor in selected = previous }
            }
        }
    }
}
