import XCTest
@testable import ELQ

final class AppDelegateStatusItemTests: XCTestCase {

    // MARK: - Status Item Image Tests

    func testStatusItemImageUsesTemplateRendering() {
        let image = AppDelegate.makeStatusItemImage()

        XCTAssertNotNil(image)
        XCTAssertEqual(image?.isTemplate, true)
    }
}
