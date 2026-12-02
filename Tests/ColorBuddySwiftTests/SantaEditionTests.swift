import XCTest
@testable import ColorBuddySwift

final class SantaEditionTests: XCTestCase {
    private let utc = TimeZone(identifier: "UTC")!

    private func date(_ month: Int, _ day: Int) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = utc
        return calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 12))!
    }

    func testSeasonRunsFromTheFirstToTheTwentySixth() {
        XCTAssertFalse(SantaEdition.isSeason(date(11, 30), timeZone: utc))
        XCTAssertTrue(SantaEdition.isSeason(date(12, 1), timeZone: utc))
        XCTAssertTrue(SantaEdition.isSeason(date(12, 26), timeZone: utc))
        XCTAssertFalse(SantaEdition.isSeason(date(12, 27), timeZone: utc))
    }

    func testDoorsOpenOneADay() {
        XCTAssertEqual(SantaEdition.lastDoor(on: date(11, 30), timeZone: utc), 0)
        XCTAssertEqual(SantaEdition.lastDoor(on: date(12, 1), timeZone: utc), 1)
        XCTAssertEqual(SantaEdition.lastDoor(on: date(12, 24), timeZone: utc), 24)
        XCTAssertEqual(SantaEdition.lastDoor(on: date(12, 26), timeZone: utc), 24)
    }

    func testTwentyFourDifferentDoors() {
        XCTAssertEqual(SantaEdition.doors.count, 24)
        XCTAssertEqual(Set(SantaEdition.doors).count, 24)
        XCTAssertTrue(Set(SantaEdition.pages).isSubset(of: SantaEdition.doors))
    }

    func testHiddenPagesAreNeverBehindADoor() {
        let hidden: Set<ColoringPage> = [.snowflake, .santaclaus]
        for door in 1...24 {
            let page = SantaEdition.page(behind: door, hidden: hidden)
            XCTAssertNotNil(page)
            XCTAssertFalse(hidden.contains(page!))
        }
        XCTAssertNil(SantaEdition.page(behind: 1, hidden: Set(SantaEdition.doors)))
    }

    func testOpenedDoorsAreKeptForOneYear() {
        let raw = SantaEdition.rawDoors([3, 1], year: 2026)
        XCTAssertEqual(SantaEdition.openedDoors(raw, year: 2026), [1, 3])
        XCTAssertEqual(SantaEdition.openedDoors(raw, year: 2027), [])
        XCTAssertEqual(SantaEdition.openedDoors("", year: 2026), [])
    }

    func testEveryPageHasItsDrawingAndThumbnail() {
        for page in SantaEdition.pages {
            XCTAssertNotNil(Bundle.main.url(forResource: page.rawValue, withExtension: "svg"), page.rawValue)
            XCTAssertNotNil(UIImage(named: "thumbnail-\(page.rawValue)"), page.rawValue)
            XCTAssertTrue(ColoringCategory.holidays.pages.contains(page))
        }
    }
}
