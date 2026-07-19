@testable import ELQ
import XCTest

final class DesignTokenTests: XCTestCase {
    func testAppSpacingScaleMatchesDesignSpec() {
        XCTAssertEqual(AppSpacing.xSmall, 4)
        XCTAssertEqual(AppSpacing.small, 8)
        XCTAssertEqual(AppSpacing.medium, 12)
        XCTAssertEqual(AppSpacing.large, 16)
        XCTAssertEqual(AppSpacing.xLarge, 24)
    }
}
