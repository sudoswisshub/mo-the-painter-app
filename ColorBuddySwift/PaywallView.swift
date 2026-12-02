import StoreKit
import SwiftUI

/// Asks this window to show the weekly limit's screen. An object rather than a closure in the
/// environment, which SwiftUI can't compare and so would update its readers every time.
@Observable
final class WeeklyLimitRequests {
    private(set) var count = 0

    func show() { count += 1 }
}

/// What shows once the week's pictures are used up. It talks about pictures, never about money;
/// the price is behind the grown-ups' question.
struct WeeklyLimitView: View {
    let onDismiss: () -> Void

    @State private var askingGrownUp = false
    @State private var unlocked = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [.appLavender, .palettePurple], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 22) {
                    Image(systemName: "paintpalette.fill")
                        .font(.system(size: 92, weight: .bold))
                        .foregroundStyle(.white)
                        .accessibilityHidden(true)
                    Text("You painted \(ColoringAllowance.weeklyLimit) new pictures this week!")
                        .font(.system(.largeTitle, design: .rounded).weight(.heavy))
                        .accessibilityAddTraits(.isHeader)
                    Text("Coloring opens again on Monday.")
                        .font(.system(.title3, design: .rounded).weight(.semibold))
                        .frame(maxWidth: 460)

                    Button {
                        unlocked = false
                        askingGrownUp = true
                    } label: {
                        Label("Grown-ups", systemImage: "lock.fill")
                            .font(.headline)
                            .padding(.horizontal, 22)
                            .frame(minHeight: 48)
                            .background(Color.black.opacity(0.22), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("limitGrownUps")
                }
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(24)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(Color.black.opacity(0.22), in: Circle())
            }
            .buttonStyle(SquishButtonStyle())
            .padding(20)
            .accessibilityLabel(Text("Close"))
            .accessibilityIdentifier("limitDismiss")
        }
        .contentShape(Rectangle())
        .sheet(isPresented: $askingGrownUp) {
            NavigationStack {
                Group {
                    if unlocked {
                        PaywallView()
                    } else {
                        ParentGateView { withAnimation { unlocked = true } }
                            .navigationTitle("For grown-ups")
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close") { askingGrownUp = false }
                    }
                }
            }
        }
        .accessibilityAddTraits(.isModal)
    }
}

/// The Mo Unlimited plans. Only ever shown behind the grown-ups' question. Apple's store view writes the
/// prices, the trial (only for families who can still have it) and the renewal terms, in the family's language.
struct PaywallView: View {
    @State private var unlimited = MoUnlimited.shared

    var body: some View {
        Group {
            if unlimited.isActive {
                ContentUnavailableView("Mo Unlimited is on", systemImage: "checkmark.seal.fill",
                                       description: Text("Your family can start as many pictures as they like."))
            } else {
                store
            }
        }
        .navigationTitle(Text(verbatim: "Mo Unlimited"))
    }

    private var store: some View {
        SubscriptionStoreView(productIDs: MoUnlimited.productIDs) {
            VStack(spacing: 14) {
                Image(systemName: "paintpalette.fill")
                    .font(.system(size: 54, weight: .bold))
                    .foregroundStyle(Color.palettePurple)
                    .accessibilityHidden(true)
                Text("As many pictures as they like")
                    .font(.system(.title, design: .rounded).weight(.heavy))
                VStack(alignment: .leading, spacing: 8) {
                    Label("New pictures without a weekly limit", systemImage: "infinity")
                    Label("Shared with your family", systemImage: "person.3.fill")
                    Label("No ads and no tracking", systemImage: "hand.raised.fill")
                }
                .font(.body)
                Text("Without it, \(ColoringAllowance.weeklyLimit) new pictures a week stay free. After the last one, coloring is locked until Monday, saved pictures too. They can still be viewed, shared and printed.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                if unlimited.isPending {
                    Label("Waiting for approval from your family.", systemImage: "hourglass")
                        .font(.footnote.weight(.semibold))
                }
            }
            .multilineTextAlignment(.center)
            .padding()
        }
        .subscriptionStoreControlStyle(.prominentPicker)
        .subscriptionStoreButtonLabel(.multiline)
        .storeButton(.visible, for: .restorePurchases)
        .storeButton(.hidden, for: .cancellation)
        .modifier(StorePolicies())
        .tint(.palettePurple)
        .onInAppPurchaseCompletion { _, result in
            await MoUnlimited.shared.finish(result)
        }
    }
}

private struct StorePolicies: ViewModifier {
    func body(content: Content) -> some View {
        if let privacy = AppInfo.privacyPolicyURL, let terms = AppInfo.termsURL {
            content
                .subscriptionStorePolicyDestination(url: privacy, for: .privacyPolicy)
                .subscriptionStorePolicyDestination(url: terms, for: .termsOfService)
                .storeButton(.visible, for: .policies)
        } else {
            content
        }
    }
}

/// Five little drops in Settings: the colored ones are the new pictures left this week.
struct WeeklyPaintDrops: View {
    @State private var allowance = ColoringAllowance.shared

    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<ColoringAllowance.weeklyLimit, id: \.self) { index in
                Image(systemName: index < allowance.remaining ? "drop.fill" : "drop")
                    .foregroundStyle(index < allowance.remaining ? Color.palettePink : Color.white.opacity(0.7))
            }
        }
        .font(.system(size: 17, weight: .bold))
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Color(red: 0.2, green: 0.19, blue: 0.3), in: Capsule())
        .padding(.vertical, 4)
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(allowance.remaining) new pictures left this week"))
        .accessibilityIdentifier("weeklyDrops")
    }
}
