@testable import QLexi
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

    func testCaptureScreenDescriptionMentionsOptionLanguagePicker() {
        XCTAssertEqual(
            HotkeyType.captureScreen.description(in: .korean),
            "화면을 캡처하여 OCR 번역합니다. Option을 함께 누르면 언어를 먼저 고릅니다"
        )
        XCTAssertEqual(
            HotkeyType.captureScreen.description(in: .english),
            "Capture the screen for OCR translation. Hold Option to choose languages first"
        )
    }
}
