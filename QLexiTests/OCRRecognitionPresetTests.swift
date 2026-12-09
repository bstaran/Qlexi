@testable import QLexi
import XCTest

final class OCRRecognitionPresetTests: XCTestCase {
    func testDefaultIsKoreanEnglish() {
        XCTAssertEqual(OCRRecognitionPreset.default, .koreanEnglish)
    }

    func testVisionLanguagesMapping() {
        XCTAssertEqual(
            OCRRecognitionPreset.koreanEnglish.visionLanguages,
            [.korean, .english]
        )
        XCTAssertEqual(OCRRecognitionPreset.english.visionLanguages, [.english])
        XCTAssertEqual(OCRRecognitionPreset.japanese.visionLanguages, [.japanese, .english])
        XCTAssertEqual(
            OCRRecognitionPreset.chinese.visionLanguages,
            [.chineseSimplified, .chineseTraditional, .english]
        )
    }

    func testTranslationSourceCodes() {
        XCTAssertEqual(OCRRecognitionPreset.koreanEnglish.translationSourceCode, "ko")
        XCTAssertEqual(OCRRecognitionPreset.english.translationSourceCode, "en")
        XCTAssertEqual(OCRRecognitionPreset.japanese.translationSourceCode, "ja")
        XCTAssertEqual(OCRRecognitionPreset.chinese.translationSourceCode, "zh-Hans")
    }

    func testParseFallsBackToDefault() {
        XCTAssertEqual(OCRRecognitionPreset.parse(nil), .koreanEnglish)
        XCTAssertEqual(OCRRecognitionPreset.parse("bogus"), .koreanEnglish)
        XCTAssertEqual(OCRRecognitionPreset.parse("japanese"), .japanese)
    }
}
