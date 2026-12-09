@testable import QLexi
import XCTest

final class DirectTranslationPresentationStateTests: XCTestCase {
    func testBeginActivatesNewIdentityAndInvalidatesPreviousIdentity() {
        var state = DirectTranslationPresentationState()

        let firstID = state.begin()
        XCTAssertTrue(state.isActive(firstID))

        let secondID = state.begin()
        XCTAssertNotEqual(firstID, secondID)
        XCTAssertFalse(state.isActive(firstID))
        XCTAssertTrue(state.isActive(secondID))
    }

    func testEndInvalidatesActiveIdentity() {
        var state = DirectTranslationPresentationState()
        let presentationID = state.begin()

        state.end()

        XCTAssertFalse(state.isActive(presentationID))
    }
}
