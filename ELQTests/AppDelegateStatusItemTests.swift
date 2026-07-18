import XCTest
@testable import ELQ

final class AppDelegateStatusItemTests: XCTestCase {

    // MARK: - Status Item Image Tests

    func testStatusItemImageUsesTemplateRendering() {
        let image = AppDelegate.makeStatusItemImage()

        XCTAssertNotNil(image)
        XCTAssertEqual(image?.isTemplate, true)
    }

    func testStatusItemImageIsCompactForMenuBar() {
        let image = AppDelegate.makeStatusItemImage()

        XCTAssertNotNil(image)
        guard let size = image?.size else {
            return
        }
        // 메뉴바 아이콘은 과대 사이즈가 되면 안 됨 (대략 22pt 이하)
        XCTAssertLessThanOrEqual(size.width, 22)
        XCTAssertLessThanOrEqual(size.height, 22)
        XCTAssertGreaterThan(size.width, 0)
        XCTAssertGreaterThan(size.height, 0)
    }
}
