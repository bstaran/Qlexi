import XCTest
@testable import ELQ

final class TranslationPromptBuilderTests: XCTestCase {

    func testTranslationPromptNormalizesLanguageCodesAndWhitespace() {
        let prompt = translationPrompt(
            sourceLanguage: "  AUTO  ",
            targetLanguage: "  EN  ",
            text: "hello"
        )

        XCTAssertTrue(prompt.contains("auto-detected language (auto)"))
        XCTAssertTrue(prompt.contains("English (EN)"))
        XCTAssertTrue(prompt.contains("Please translate the following auto-detected language text into English:"))
    }

    func testTranslationPromptUsesDefaultLanguageNamesForUnknownCodes() {
        let prompt = translationPrompt(
            sourceLanguage: "xx",
            targetLanguage: "yy",
            text: "test"
        )

        XCTAssertTrue(prompt.contains("xx (xx)"))
        XCTAssertTrue(prompt.contains("yy (yy)"))
    }

    func testTranslationPromptContainsOriginalTextVerbatim() {
        let input = "첫 줄\nSecond line\n第三行"
        let prompt = translationPrompt(
            sourceLanguage: "ko",
            targetLanguage: "en",
            text: input
        )

        XCTAssertTrue(prompt.contains(input))
    }
}
