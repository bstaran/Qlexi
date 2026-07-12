@testable import ELQ
import XCTest

final class ClipboardDoubleCopyDetectorTests: XCTestCase {
    func testSameTextTwiceWithinIntervalReturnsTextOnce() {
        var detector = ClipboardDoubleCopyDetector(interval: 0.8)
        let start = Date(timeIntervalSince1970: 1_000)

        XCTAssertNil(detector.register(text: "Hello", at: start))
        XCTAssertEqual(detector.register(text: "Hello", at: start.addingTimeInterval(0.4)), "Hello")
        XCTAssertNil(detector.register(text: "Hello", at: start.addingTimeInterval(0.5)))
    }

    func testDifferentTextDoesNotTriggerAndBecomesNewCandidate() {
        var detector = ClipboardDoubleCopyDetector(interval: 0.8)
        let start = Date(timeIntervalSince1970: 1_000)

        XCTAssertNil(detector.register(text: "First", at: start))
        XCTAssertNil(detector.register(text: "Second", at: start.addingTimeInterval(0.2)))
        XCTAssertEqual(detector.register(text: "Second", at: start.addingTimeInterval(0.4)), "Second")
    }

    func testCopyAfterIntervalBecomesNewCandidate() {
        var detector = ClipboardDoubleCopyDetector(interval: 0.8)
        let start = Date(timeIntervalSince1970: 1_000)

        XCTAssertNil(detector.register(text: "Hello", at: start))
        XCTAssertNil(detector.register(text: "Hello", at: start.addingTimeInterval(0.81)))
        XCTAssertEqual(detector.register(text: "Hello", at: start.addingTimeInterval(1.0)), "Hello")
    }

    func testWhitespaceResetsCandidate() {
        var detector = ClipboardDoubleCopyDetector(interval: 0.8)
        let start = Date(timeIntervalSince1970: 1_000)

        XCTAssertNil(detector.register(text: "Hello", at: start))
        XCTAssertNil(detector.register(text: " \n\t", at: start.addingTimeInterval(0.2)))
        XCTAssertNil(detector.register(text: "Hello", at: start.addingTimeInterval(0.4)))
        XCTAssertEqual(detector.register(text: "Hello", at: start.addingTimeInterval(0.6)), "Hello")
    }

    func testMonitorStateTriggersOnlyForTwoSeparateSameTextChanges() {
        var state = ClipboardDoubleCopyMonitorState(initialChangeCount: 10, interval: 0.8)
        let start = Date(timeIntervalSince1970: 1_000)

        XCTAssertNil(state.process(changeCount: 11, text: "Hello", at: start))
        XCTAssertNil(state.process(changeCount: 11, text: "Hello", at: start.addingTimeInterval(0.1)))
        XCTAssertEqual(
            state.process(changeCount: 12, text: "Hello", at: start.addingTimeInterval(0.2)),
            "Hello"
        )
    }

    func testMonitorStateDoesNotTriggerForDifferentTextChanges() {
        var state = ClipboardDoubleCopyMonitorState(initialChangeCount: 10, interval: 0.8)
        let start = Date(timeIntervalSince1970: 1_000)

        XCTAssertNil(state.process(changeCount: 11, text: "First", at: start))
        XCTAssertNil(state.process(changeCount: 12, text: "Second", at: start.addingTimeInterval(0.2)))
        XCTAssertEqual(
            state.process(changeCount: 13, text: "Second", at: start.addingTimeInterval(0.4)),
            "Second"
        )
    }

    func testMonitorStateDropsForwardJumpAndResetsCandidate() {
        var state = ClipboardDoubleCopyMonitorState(initialChangeCount: 10, interval: 0.8)
        let start = Date(timeIntervalSince1970: 1_000)

        XCTAssertNil(state.process(changeCount: 11, text: "Hello", at: start))
        XCTAssertNil(state.process(changeCount: 13, text: "Hello", at: start.addingTimeInterval(0.1)))
        XCTAssertNil(state.process(changeCount: 14, text: "Hello", at: start.addingTimeInterval(0.2)))
        XCTAssertEqual(
            state.process(changeCount: 15, text: "Hello", at: start.addingTimeInterval(0.3)),
            "Hello"
        )
    }

    func testMonitorStateDropsRegressionAndResetsCandidate() {
        var state = ClipboardDoubleCopyMonitorState(initialChangeCount: 10, interval: 0.8)
        let start = Date(timeIntervalSince1970: 1_000)

        XCTAssertNil(state.process(changeCount: 11, text: "Hello", at: start))
        XCTAssertNil(state.process(changeCount: 9, text: "Hello", at: start.addingTimeInterval(0.1)))
        XCTAssertNil(state.process(changeCount: 10, text: "Hello", at: start.addingTimeInterval(0.2)))
        XCTAssertEqual(
            state.process(changeCount: 11, text: "Hello", at: start.addingTimeInterval(0.3)),
            "Hello"
        )
    }

    func testMonitorStateDropsIntegerWrapAndResetsCandidate() {
        var state = ClipboardDoubleCopyMonitorState(initialChangeCount: Int.max - 1, interval: 0.8)
        let start = Date(timeIntervalSince1970: 1_000)

        XCTAssertNil(state.process(changeCount: Int.max, text: "Hello", at: start))
        XCTAssertNil(state.process(changeCount: Int.min, text: "Hello", at: start.addingTimeInterval(0.1)))
        XCTAssertNil(state.process(changeCount: Int.min + 1, text: "Hello", at: start.addingTimeInterval(0.2)))
        XCTAssertEqual(
            state.process(changeCount: Int.min + 2, text: "Hello", at: start.addingTimeInterval(0.3)),
            "Hello"
        )
    }

    func testMonitorStateDropsSnapshotThatChangesWhileReadingText() {
        var state = ClipboardDoubleCopyMonitorState(initialChangeCount: 10, interval: 0.8)
        let start = Date(timeIntervalSince1970: 1_000)

        XCTAssertNil(
            state.process(
                snapshot: ClipboardReadSnapshot(changeCountBefore: 11, text: "Second", changeCountAfter: 12),
                at: start
            )
        )
        XCTAssertNil(
            state.process(
                snapshot: ClipboardReadSnapshot(changeCountBefore: 13, text: "Second", changeCountAfter: 13),
                at: start.addingTimeInterval(0.1)
            )
        )
        XCTAssertEqual(
            state.process(
                snapshot: ClipboardReadSnapshot(changeCountBefore: 14, text: "Second", changeCountAfter: 14),
                at: start.addingTimeInterval(0.2)
            ),
            "Second"
        )
    }
}
