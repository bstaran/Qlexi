@testable import QLexi
import XCTest

final class DirectTranslationPinStateTests: XCTestCase {
    func testInitialStateAllowsContextDismissalAndDisablesWindowMovement() {
        let state = DirectTranslationPinState()

        XCTAssertFalse(state.isPinned)
        XCTAssertTrue(state.allowsContextDismissal)
        XCTAssertFalse(state.isMovableByWindowBackground)
    }

    func testSetPinnedEnablesWindowMovementAndDisablesContextDismissal() {
        var state = DirectTranslationPinState()

        state.setPinned(true)

        XCTAssertTrue(state.isPinned)
        XCTAssertFalse(state.allowsContextDismissal)
        XCTAssertTrue(state.isMovableByWindowBackground)
    }

    func testSetPinnedFalseRestoresInitialBehavior() {
        var state = DirectTranslationPinState()
        state.setPinned(true)

        state.setPinned(false)

        XCTAssertFalse(state.isPinned)
        XCTAssertTrue(state.allowsContextDismissal)
        XCTAssertFalse(state.isMovableByWindowBackground)
    }

    func testPanelPositionPreservationSurvivesUnpinUntilStateReset() {
        var state = DirectTranslationPinState()

        XCTAssertFalse(state.preservesPanelPosition)

        state.setPinned(true)
        XCTAssertTrue(state.preservesPanelPosition)

        state.setPinned(false)
        XCTAssertTrue(state.preservesPanelPosition)

        state.reset()
        XCTAssertFalse(state.preservesPanelPosition)
    }
}
