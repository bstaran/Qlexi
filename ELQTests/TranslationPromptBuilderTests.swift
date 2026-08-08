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

    func testTranslationPromptPreservesMeaningToneAndFormality() {
        let prompt = translationPrompt(
            sourceLanguage: "en",
            targetLanguage: "ko",
            text: "Could you send me the report?"
        )

        XCTAssertTrue(prompt.contains("Preserve the original meaning, intent, tone, and level of formality."))
    }

    func testTranslationPromptPrefersNaturalExpressionOverLiteralTranslation() {
        let prompt = translationPrompt(
            sourceLanguage: "en",
            targetLanguage: "ko",
            text: "It's raining cats and dogs."
        )

        XCTAssertTrue(
            prompt.contains(
                "Prefer natural Korean expressions and sentence structures over literal word-for-word translation."
            )
        )
    }

    func testTranslationPromptPreservesContentAndReturnsOnlyTranslation() {
        let prompt = translationPrompt(
            sourceLanguage: "ko",
            targetLanguage: "en",
            text: "1. ELQ 2. Swift 5.9"
        )

        XCTAssertTrue(prompt.contains("without adding or removing information"))
        XCTAssertTrue(prompt.contains("Preserve paragraph breaks, lists, punctuation, names, numbers, and technical terms"))
        XCTAssertTrue(prompt.contains("Return only the translated text."))
    }

    func testTranslationPromptRequiresTargetLanguageOutputEvenForShortText() {
        let prompt = translationPrompt(
            sourceLanguage: "auto",
            targetLanguage: "ko",
            text: "hello"
        )

        XCTAssertTrue(prompt.contains("Must write the result in Korean"))
        XCTAssertTrue(prompt.contains("Do not return the source text unchanged"))
    }
}
