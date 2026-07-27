@testable import ELQ
import Carbon
import XCTest

final class OCRCaptureHotkeyVariantTests: XCTestCase {
    func testLanguagePickerVariantAddsOptionWhenMissing() {
        let base = HotkeyData(
            keyCode: UInt32(kVK_ANSI_O),
            modifiers: UInt32(cmdKey | shiftKey)
        )
        let variant = base.languagePickerVariant()
        XCTAssertEqual(variant?.keyCode, base.keyCode)
        XCTAssertEqual(variant?.modifiers, UInt32(cmdKey | shiftKey | optionKey))
    }

    func testLanguagePickerVariantNilWhenOptionAlreadyPresent() {
        let base = HotkeyData(
            keyCode: UInt32(kVK_ANSI_O),
            modifiers: UInt32(cmdKey | optionKey)
        )
        XCTAssertNil(base.languagePickerVariant())
    }
}
