import Foundation
import Observation
import StoreKit

/// The Mo Unlimited subscription: monthly or yearly, the yearly one beginning with a free trial set up in
/// App Store Connect. Prices and the trial are never written here; StoreKit provides them.
@MainActor
@Observable
final class MoUnlimited {
    static let shared = MoUnlimited()

    nonisolated static let monthlyID = "com.alice.turcanu.ColorBuddySwift.unlimited.monthly"
    nonisolated static let yearlyID = "com.alice.turcanu.ColorBuddySwift.unlimited.yearly"
    nonisolated static let productIDs = [yearlyID, monthlyID]

    private static let cachedUntilKey = "ColorBuddySwift.unlimitedUntil"

    private var isEntitled: Bool
    var isActive: Bool {
        #if DEBUG
        if debugPretendFree { return false }
        if debugPretendPro { return true }
        #endif
        return isEntitled
    }
    #if DEBUG
    private static let debugKey = "ColorBuddySwift.debugPretendFree"
    /// Debug builds only: behave as if there were no subscription, so the paywall can be reached.
    var debugPretendFree = UserDefaults.standard.bool(forKey: MoUnlimited.debugKey) {
        didSet {
            UserDefaults.standard.set(debugPretendFree, forKey: Self.debugKey)
            if debugPretendFree { debugPretendPro = false }
        }
    }
    private static let debugProKey = "ColorBuddySwift.debugPretendPro"
    /// Debug builds only: behave as if Mo Unlimited were owned, without a purchase.
    var debugPretendPro = UserDefaults.standard.bool(forKey: MoUnlimited.debugProKey) {
        didSet {
            UserDefaults.standard.set(debugPretendPro, forKey: Self.debugProKey)
            if debugPretendPro { debugPretendFree = false }
        }
    }
    #endif
    /// Ask to Buy: the purchase waits for someone else in the family to approve it.
    private(set) var isPending = false

    @ObservationIgnored private var updates: Task<Void, Never>?

    private init() {
        // Until StoreKit has answered, a family that had a subscription when the app was last open keeps it,
        // so an artist opening a picture straight at launch never meets the limit by mistake.
        let until = UserDefaults.standard.object(forKey: Self.cachedUntilKey) as? Date
        isEntitled = until.map { $0 > .now } ?? false
    }

    /// Begins listening to the App Store, at launch. The unit tests call it themselves: StoreKit stays with
    /// whichever store it first talked to, and their test store only exists once a test has begun.
    func start() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await update in Transaction.updates {
                guard case .verified(let transaction) = update else { continue }
                await self?.apply(transaction)
                await transaction.finish()
            }
        }
        Task { await refresh() }
    }

    /// Asks StoreKit what is owned now. Entitlements are kept on the device, so this works offline.
    func refresh() async {
        guard updates != nil else { return }
        var until: Date?
        for await entitlement in Transaction.currentEntitlements {
            guard case .verified(let transaction) = entitlement,
                  Self.productIDs.contains(transaction.productID),
                  transaction.revocationDate == nil, !transaction.isUpgraded else { continue }
            // Listed here means entitled, even past the expiration date (a billing grace period).
            let end = max(transaction.expirationDate ?? .distantFuture, Date.now.addingTimeInterval(60 * 60))
            until = max(until ?? end, end)
        }
        if until != nil { isPending = false }
        if isEntitled != (until != nil) { isEntitled = until != nil }
        UserDefaults.standard.set(until, forKey: Self.cachedUntilKey)
    }

    /// A purchase unlocks straight from its own verified transaction: the list of entitlements
    /// can take a moment to include it, and a family that just paid must not see the limit again.
    private func apply(_ transaction: Transaction) async {
        if Self.productIDs.contains(transaction.productID), transaction.revocationDate == nil, !transaction.isUpgraded,
           let end = transaction.expirationDate, end > .now {
            isPending = false
            isEntitled = true
            UserDefaults.standard.set(end, forKey: Self.cachedUntilKey)
        } else {
            await refresh()
        }
    }

    func finish(_ result: Result<Product.PurchaseResult, Error>) async {
        guard case .success(let purchase) = result else { return }
        switch purchase {
        case .success(.verified(let transaction)):
            await apply(transaction)
            await transaction.finish()
        case .pending:
            isPending = true
        default:
            break
        }
    }
}
