import XCTest
@testable import ColorBuddySwift

/// The welcome screen shows until the current version of the Privacy Policy and Terms of Use is accepted.
final class LegalConsentTests: XCTestCase {
    func testNothingStoredIsNotAccepted() {
        XCTAssertFalse(LegalConsent.isAccepted(""))
    }

    func testCurrentVersionIsAccepted() {
        XCTAssertTrue(LegalConsent.isAccepted(LegalConsent.version))
    }

    func testAnOlderVersionAsksAgain() {
        XCTAssertFalse(LegalConsent.isAccepted(LegalConsent.version + "-old"))
    }

    func testPolicyAddressesExist() {
        XCTAssertNotNil(AppInfo.privacyPolicyURL)
        XCTAssertNotNil(AppInfo.termsURL)
    }
}
