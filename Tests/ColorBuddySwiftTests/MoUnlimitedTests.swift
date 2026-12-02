import StoreKit
import StoreKitTest
import XCTest
@testable import ColorBuddySwift

@MainActor
final class MoUnlimitedTests: XCTestCase {
    private var session: SKTestSession!

    override func setUp() async throws {
        session = try SKTestSession(configurationFileNamed: "Mo")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        MoUnlimited.shared.start()
        await MoUnlimited.shared.refresh()
    }

    override func tearDown() async throws {
        session.clearTransactions()
        try await waitUntil(active: false)
    }

    /// The test store reports purchases, refunds and expirations a moment later.
    private func waitUntil(active: Bool) async throws {
        for _ in 0..<200 where MoUnlimited.shared.isActive != active {
            try await Task.sleep(for: .milliseconds(100))
            await MoUnlimited.shared.refresh()
        }
    }

    func testOnlyTheYearlyPlanBeginsWithThreeFreeDays() async throws {
        let products = try await Product.products(for: MoUnlimited.productIDs)
        XCTAssertEqual(Set(products.map(\.id)), Set(MoUnlimited.productIDs))
        for product in products {
            if product.id == MoUnlimited.yearlyID {
                let offer = try XCTUnwrap(product.subscription?.introductoryOffer)
                XCTAssertEqual(offer.paymentMode, .freeTrial)
                XCTAssertEqual(offer.period.unit, .day)
                XCTAssertEqual(offer.period.value, 3)
            } else {
                XCTAssertNil(product.subscription?.introductoryOffer)
            }
            XCTAssertTrue(product.isFamilyShareable)
        }
        let prices = Dictionary(uniqueKeysWithValues: products.map { ($0.id, $0.price) })
        XCTAssertEqual(prices[MoUnlimited.monthlyID], 5)
        XCTAssertEqual(prices[MoUnlimited.yearlyID], 40)
    }

    func testBuyingUnlocksAndARefundLocksAgain() async throws {
        XCTAssertFalse(MoUnlimited.shared.isActive)
        let transaction = try await session.buyProduct(identifier: MoUnlimited.yearlyID)
        try await waitUntil(active: true)
        XCTAssertTrue(MoUnlimited.shared.isActive)

        try session.refundTransaction(identifier: UInt(transaction.id))
        try await waitUntil(active: false)
        XCTAssertFalse(MoUnlimited.shared.isActive)
    }

    func testAnExpiredSubscriptionLocksAgain() async throws {
        // Time runs fast instead of using expireSubscription, which leaves StoreKit's own list of
        // entitlements with the old end date (iOS 27.2 simulator).
        session.timeRate = .oneRenewalEveryTwoSeconds
        let transaction = try await session.buyProduct(identifier: MoUnlimited.monthlyID)
        try await waitUntil(active: true)
        XCTAssertTrue(MoUnlimited.shared.isActive)
        try session.disableAutoRenewForTransaction(identifier: UInt(transaction.id))
        try await waitUntil(active: false)
        XCTAssertFalse(MoUnlimited.shared.isActive)
    }
}
