import NaturalLanguage
import XCTest
@testable import QLexi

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

    func testMapsAppLanguageCodesToNLLanguage() {
        XCTAssertEqual(LanguageDetector.nlLanguage(for: "ko"), .korean)
        XCTAssertEqual(LanguageDetector.nlLanguage(for: "EN"), .english)
        XCTAssertEqual(LanguageDetector.nlLanguage(for: " ja "), .japanese)
        XCTAssertEqual(LanguageDetector.nlLanguage(for: "zh-Hans"), .simplifiedChinese)
        XCTAssertEqual(LanguageDetector.nlLanguage(for: "es"), .spanish)
        XCTAssertEqual(LanguageDetector.nlLanguage(for: "fr"), .french)
        XCTAssertEqual(LanguageDetector.nlLanguage(for: "de"), .german)
        XCTAssertNil(LanguageDetector.nlLanguage(for: "auto"))
        XCTAssertNil(LanguageDetector.nlLanguage(for: "it"))
    }

    func testDetectsSingleUppercaseEnglishWordsWithPreferredLanguageFallback() {
        for word in ["APPLE", "ERROR", "DEFAULT", "HELLO", "SETTINGS"] {
            XCTAssertEqual(
                LanguageDetector.detect(for: word, preferredLanguageCodes: ["ko", "en"]),
                "en",
                "Expected English detection for \(word)"
            )
        }
    }

    func testDetectsSingleKoreanWordWithPreferredLanguageFallback() {
        XCTAssertEqual(
            LanguageDetector.detect(for: "사과", preferredLanguageCodes: ["ko", "en"]),
            "ko"
        )
    }

    func testHighConfidenceThirdLanguageIsNotOverriddenByPreferredFallback() {
        XCTAssertEqual(
            LanguageDetector.detect(for: "こんにちは", preferredLanguageCodes: ["ko", "en"]),
            "ja"
        )
        XCTAssertEqual(
            LanguageDetector.detect(for: "Bonjour", preferredLanguageCodes: ["ko", "en"]),
            "fr"
        )
    }

    func testFallbackRequiresAtLeastTwoUniquePreferredLanguages() {
        XCTAssertNil(LanguageDetector.detect(for: "APPLE", preferredLanguageCodes: ["ko"]))
        XCTAssertNil(LanguageDetector.detect(for: "APPLE", preferredLanguageCodes: ["ko", "ko"]))
        XCTAssertNil(LanguageDetector.detect(for: "12345", preferredLanguageCodes: ["en"]))
    }

    func testNonLinguisticInputReturnsNilEvenWithPreferredLanguages() {
        XCTAssertNil(LanguageDetector.detect(for: "12345", preferredLanguageCodes: ["ko", "en"]))
        XCTAssertNil(LanguageDetector.detect(for: "???", preferredLanguageCodes: ["ko", "en"]))
    }
}
