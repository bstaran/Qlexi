import NaturalLanguage
import XCTest
@testable import ELQ

final class LanguageDetectorTests: XCTestCase {
    func testMapsSupportedNLLanguages() {
        XCTAssertEqual(LanguageDetector.mapCode(for: .korean), "ko")
        XCTAssertEqual(LanguageDetector.mapCode(for: .english), "en")
        XCTAssertEqual(LanguageDetector.mapCode(for: .japanese), "ja")
        XCTAssertEqual(LanguageDetector.mapCode(for: .simplifiedChinese), "zh-Hans")
        XCTAssertEqual(LanguageDetector.mapCode(for: .spanish), "es")
        XCTAssertEqual(LanguageDetector.mapCode(for: .french), "fr")
        XCTAssertEqual(LanguageDetector.mapCode(for: .german), "de")
    }

    func testMapsUnsupportedLanguageToNil() {
        XCTAssertNil(LanguageDetector.mapCode(for: .italian))
    }

    /// Short strings often fail the confidence gate (< 0.5).
    /// `nil` is an allowed outcome; do not assert a specific language for "hello".
    func testShortStringDetectionAllowsNilWhenConfidenceIsLow() {
        let result = LanguageDetector.detect(for: "hello")
        // Documented: low-confidence detections may return nil.
        // If a language is returned, it must be a mapped code.
        if let result {
            let allowed = ["ko", "en", "ja", "zh-Hans", "es", "fr", "de"]
            XCTAssertTrue(allowed.contains(result), "Unexpected mapped code: \(result)")
        }
    }
}
