import XCTest
@testable import QLexi

final class AIProviderSelectionTests: XCTestCase {
    func testBuiltInRawValueRoundTrip() {
        let selection = AIProviderSelection.builtIn(.openai)
        XCTAssertEqual(selection.rawValue, "openai")
        XCTAssertEqual(AIProviderSelection(rawValue: "openai"), .builtIn(.openai))

        let xaiSelection = AIProviderSelection.builtIn(.xai)
        XCTAssertEqual(xaiSelection.rawValue, "xai")
        XCTAssertEqual(AIProviderSelection(rawValue: "xai"), .builtIn(.xai))
    }

    func testCustomRawValueRoundTrip() {
        let id = UUID(uuidString: "A0EEBC99-9C0B-4EF8-BB6D-6BB9BD380A11")!
        let selection = AIProviderSelection.custom(id)
        XCTAssertEqual(selection.rawValue, "custom:a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11")
        XCTAssertEqual(AIProviderSelection(rawValue: selection.rawValue), .custom(id))
    }

    func testParseInvalidFallsBackToClaude() {
        XCTAssertEqual(AIProviderSelection.parse("nope"), .builtIn(.claude))
        XCTAssertEqual(AIProviderSelection.parse(nil), .builtIn(.claude))
        XCTAssertEqual(AIProviderSelection.parse("custom:not-a-uuid"), .builtIn(.claude))
    }

    func testInitRejectsUnknownBuiltIn() {
        XCTAssertNil(AIProviderSelection(rawValue: "nope"))
        XCTAssertNil(AIProviderSelection(rawValue: "custom:not-a-uuid"))
    }
}
