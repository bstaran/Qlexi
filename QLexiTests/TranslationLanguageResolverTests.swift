import XCTest
@testable import QLexi

final class TranslationLanguageResolverTests: XCTestCase {
    func testKeepsLanguagesWhenSourceIsNotAuto() {
        let result = TranslationLanguageResolver.resolve(
            source: "en",
            target: "en",
            primary: "ko",
            secondary: "en",
            detected: "en"
        )
        XCTAssertEqual(result.source, "en")
        XCTAssertEqual(result.target, "en")
    }

    func testKeepsConfiguredTargetWhenDetectionFailsAndTargetIsSecondary() {
        let result = TranslationLanguageResolver.resolve(
            source: "auto",
            target: "en",
            primary: "ko",
            secondary: "en",
            detected: nil
        )
        XCTAssertEqual(result.source, "auto")
        XCTAssertEqual(result.target, "en")
    }

    func testKeepsPrimaryWhenDetectionFailsAndTargetIsPrimary() {
        let result = TranslationLanguageResolver.resolve(
            source: "auto",
            target: "ko",
            primary: "ko",
            secondary: "en",
            detected: nil
        )
        XCTAssertEqual(result.source, "auto")
        XCTAssertEqual(result.target, "ko")
    }

    func testKeepsTargetWhenDetectionFailsOutsidePrimarySecondaryPair() {
        let result = TranslationLanguageResolver.resolve(
            source: "auto",
            target: "ja",
            primary: "ko",
            secondary: "en",
            detected: nil
        )
        XCTAssertEqual(result.source, "auto")
        XCTAssertEqual(result.target, "ja")
    }

    func testFlipsToPrimaryWhenDetectedEqualsTargetAndTargetIsSecondary() {
        let result = TranslationLanguageResolver.resolve(
            source: "auto",
            target: "en",
            primary: "ko",
            secondary: "en",
            detected: "en"
        )
        XCTAssertEqual(result.source, "en")
        XCTAssertEqual(result.target, "ko")
    }

    func testFlipsToSecondaryWhenDetectedEqualsTargetAndTargetIsPrimary() {
        let result = TranslationLanguageResolver.resolve(
            source: "auto",
            target: "ko",
            primary: "ko",
            secondary: "en",
            detected: "ko"
        )
        XCTAssertEqual(result.source, "ko")
        XCTAssertEqual(result.target, "en")
    }

    func testKeepsTargetWhenDetectedEqualsTargetOutsidePrimarySecondaryPair() {
        let result = TranslationLanguageResolver.resolve(
            source: "auto",
            target: "ja",
            primary: "ko",
            secondary: "en",
            detected: "ja"
        )
        XCTAssertEqual(result.source, "auto")
        XCTAssertEqual(result.target, "ja")
    }

    func testKeepsTargetWhenDetectedDiffersFromTarget() {
        let result = TranslationLanguageResolver.resolve(
            source: "auto",
            target: "en",
            primary: "ko",
            secondary: "en",
            detected: "ja"
        )
        XCTAssertEqual(result.source, "auto")
        XCTAssertEqual(result.target, "en")
    }
}
