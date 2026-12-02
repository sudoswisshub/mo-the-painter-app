import XCTest
@testable import ColorBuddySwift

@MainActor
final class ColoringAllowanceTests: XCTestCase {
    private let utc = TimeZone(identifier: "UTC")!
    private var now = Date()
    private var unlimited = false
    private var stored: Data?

    override func setUp() async throws {
        stored = nil
        unlimited = false
        now = date(2)
    }

    /// December 2026; the 7th is a Monday.
    private func date(_ day: Int, hour: Int = 12) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = utc
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    private func make() -> ColoringAllowance {
        ColoringAllowance(storage: .init(load: { self.stored }, save: { self.stored = $0 }),
                          now: { self.now }, timeZone: { self.utc }, isUnlimited: { self.unlimited })
    }

    private func useUp(_ allowance: ColoringAllowance) {
        for _ in 0..<5 { XCTAssertTrue(allowance.take(UUID())) }
    }

    func testFiveNewPicturesThenTheLimit() {
        let allowance = make()
        useUp(allowance)
        XCTAssertFalse(allowance.begin(UUID()))
        XCTAssertEqual(allowance.remaining, 0)
    }

    func testABlankPageGivesItsPlaceBack() {
        let allowance = make()
        for _ in 0..<20 {
            let id = UUID()
            XCTAssertTrue(allowance.begin(id))
            allowance.closed(id)
        }
        XCTAssertEqual(allowance.remaining, 5)
    }

    func testAPictureCountsOnce() {
        let allowance = make()
        let id = UUID()
        XCTAssertTrue(allowance.begin(id))
        for _ in 0..<10 { allowance.colored(id) }
        XCTAssertEqual(allowance.remaining, 4)
    }

    func testASavedPictureNeverCounts() {
        let allowance = make()
        allowance.colored(UUID())
        XCTAssertEqual(allowance.remaining, 5)
    }

    func testALastSaveAfterClosingCounts() {
        let allowance = make()
        let id = UUID()
        XCTAssertTrue(allowance.begin(id))
        allowance.closed(id)
        allowance.colored(id)
        XCTAssertEqual(allowance.remaining, 4)
    }

    func testOpenBlankPagesHoldTheirPlaces() {
        let allowance = make()
        for _ in 0..<5 { XCTAssertTrue(allowance.begin(UUID())) }
        XCTAssertFalse(allowance.begin(UUID()))
    }

    func testStartsOverOnMonday() {
        let allowance = make()
        useUp(allowance)
        now = date(6, hour: 23)
        XCTAssertFalse(allowance.begin(UUID()))
        now = date(7, hour: 0)
        XCTAssertTrue(allowance.begin(UUID()))
    }

    func testTheCountOutlivesARelaunch() {
        useUp(make())
        XCTAssertFalse(make().begin(UUID()))
    }

    func testAClockSetBackGivesNothingAndDoesNotLockTheApp() {
        now = date(30)
        let allowance = make()
        useUp(allowance)
        now = date(2)
        XCTAssertFalse(allowance.begin(UUID()))
        now = date(7)
        XCTAssertTrue(allowance.begin(UUID()))
    }

    func testTheCalendarPictureIsFreeOnceADay() {
        let allowance = make()
        useUp(allowance)
        let gift = UUID()
        XCTAssertTrue(allowance.begin(gift, isGift: true))
        XCTAssertFalse(allowance.begin(UUID(), isGift: true), "one at a time, whatever the window")
        allowance.colored(gift)
        XCTAssertFalse(allowance.begin(UUID(), isGift: true))
        now = date(3)
        XCTAssertTrue(allowance.begin(UUID(), isGift: true))
    }

    func testTheCalendarPictureLeavesTheWeekAlone() {
        let allowance = make()
        let gift = UUID()
        XCTAssertTrue(allowance.begin(gift, isGift: true))
        allowance.colored(gift)
        XCTAssertEqual(allowance.remaining, 5)
    }

    func testSavedPicturesLockAfterTheFifthUntilMonday() {
        let allowance = make()
        let saved = UUID()
        XCTAssertTrue(allowance.reopen(saved))
        useUp(allowance)
        XCTAssertFalse(allowance.reopen(saved))
        XCTAssertFalse(make().reopen(saved), "also after a relaunch")
        now = date(7, hour: 0)
        XCTAssertTrue(allowance.reopen(saved))
    }

    func testOpenBlankPagesDoNotLockSavedPictures() {
        let allowance = make()
        for _ in 0..<5 { XCTAssertTrue(allowance.begin(UUID())) }
        XCTAssertTrue(allowance.reopen(UUID()))
    }

    func testACopyOrScanThatUsedTheLastPlaceOpensOnce() {
        let allowance = make()
        for _ in 0..<4 { XCTAssertTrue(allowance.take(UUID())) }
        let scan = UUID()
        XCTAssertTrue(allowance.take(scan))
        XCTAssertTrue(allowance.reopen(scan))
        XCTAssertFalse(allowance.reopen(scan))
    }

    func testSubscribingUnlocksSavedPictures() {
        let allowance = make()
        useUp(allowance)
        unlimited = true
        XCTAssertTrue(allowance.reopen(UUID()))
    }

    func testTheCalendarPictureStaysFreeWhileLocked() {
        let allowance = make()
        useUp(allowance)
        let gift = UUID()
        XCTAssertTrue(allowance.begin(gift, isGift: true))
        allowance.colored(gift)
        XCTAssertFalse(allowance.reopen(gift))
    }

    func testACountSavedWithFewerFieldsStillLoads() throws {
        useUp(make())
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: XCTUnwrap(stored)) as? [String: Any])
        json["unopened"] = nil
        stored = try JSONSerialization.data(withJSONObject: json)
        XCTAssertEqual(make().remaining, 0)
    }

    func testSubscribersAreNeverCounted() {
        unlimited = true
        let allowance = make()
        for _ in 0..<20 { XCTAssertTrue(allowance.take(UUID())) }
        unlimited = false
        XCTAssertEqual(allowance.remaining, 5)
    }
}
