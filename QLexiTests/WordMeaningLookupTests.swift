//
//  WordMeaningLookupTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

final class WordMeaningLookupTests: XCTestCase {

    func testPromptRequiresMeaningAndUsageInTargetLanguage() {
        let prompt = WordMeaningLookup.prompt(
            word: "hello",
            sentence: "She said hello.",
            targetLanguage: "ko"
        )

        XCTAssertTrue(prompt.contains("Korean"))
        XCTAssertTrue(prompt.contains("meaning") && prompt.contains("usage"))
        XCTAssertTrue(prompt.contains("exclusively in Korean (ko)"))
        XCTAssertTrue(prompt.contains("Return only a JSON object"))
        XCTAssertTrue(prompt.contains("Do not translate \"forms\" or \"baseForm\" values"))
        XCTAssertFalse(prompt.contains("다음 문장에서"))
    }

    func testLookupSendsConfiguredTargetLanguageToAIProvider() async throws {
        let service = MockAIService()
        let expectedLanguages = [
            (code: "ko", name: "Korean"),
            (code: "en", name: "English"),
            (code: "ja", name: "Japanese")
        ]

        for language in expectedLanguages {
            _ = try await WordMeaningLookup.lookup(
                word: "run",
                sentence: "I run every morning.",
                targetLanguage: language.code,
                using: service
            )

            let messages = await service.lastChatMessages
            let message = try XCTUnwrap(messages?.first)
            XCTAssertTrue(message.content.contains("\(language.name) (\(language.code))"))
            XCTAssertTrue(message.content.contains("exclusively"))
        }

        let chatCallCount = await service.chatCallCount
        XCTAssertEqual(chatCallCount, expectedLanguages.count)
    }

    func testPromptFallsBackToEnglishNameForEmptyTarget() {
        let prompt = WordMeaningLookup.prompt(
            word: "hello",
            sentence: "She said hello.",
            targetLanguage: "  "
        )

        XCTAssertTrue(prompt.contains("English"))
    }

    func testParseExtractsJSONObject() {
        let response = """
        Here you go:
        {
          "meaning": "달리다",
          "usage": "빠르게 이동하다",
          "forms": "past: ran, p.p.: run",
          "baseForm": "run"
        }
        """

        let info = WordMeaningLookup.parse(response)

        XCTAssertEqual(info.meaning, "달리다")
        XCTAssertEqual(info.usage, "빠르게 이동하다")
        XCTAssertEqual(info.forms, "past: ran, p.p.: run")
        XCTAssertEqual(info.baseForm, "run")
    }

    func testParseTreatsNullStringsAsNil() {
        let response = """
        {"meaning":"사과","usage":"과일","forms":"null","baseForm":"null"}
        """

        let info = WordMeaningLookup.parse(response)

        XCTAssertEqual(info.meaning, "사과")
        XCTAssertNil(info.forms)
        XCTAssertNil(info.baseForm)
    }

    func testParseFallsBackWhenJSONMissing() {
        let info = WordMeaningLookup.parse("plain text meaning")

        XCTAssertEqual(info.meaning, "plain text meaning")
        XCTAssertEqual(info.usage, "")
        XCTAssertNil(info.forms)
    }

    func testDisplaySegmentsDelegatesToVerbFormsDisplay() {
        let info = WordMeaningInfo(
            meaning: "가다",
            usage: "",
            forms: "past: went, p.p.: gone",
            baseForm: "go"
        )

        let segments = WordMeaningLookup.displaySegments(word: "went", info: info)

        XCTAssertEqual(segments?.map(\.label), ["pres.", "past", "p.p."])
        XCTAssertEqual(segments?.map(\.value), ["go", "went", "gone"])
    }
}
