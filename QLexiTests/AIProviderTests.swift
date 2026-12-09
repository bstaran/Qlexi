//
//  AIProviderTests.swift
//  QLexiTests
//

@testable import QLexi
import XCTest

final class AIProviderTests: XCTestCase {
    func testSettingsSelectableProvidersMatchSupportedProviders() {
        XCTAssertEqual(
            AIProvider.settingsSelectableProviders,
            [.claude, .openai, .xai, .openrouter, .gemini, .ollama]
        )
        XCTAssertEqual(AIProvider.settingsSelectableProviders, AIProvider.allCases)
    }

    func testXAIBaseURLAndCompatibility() {
        XCTAssertEqual(
            AIProvider.xai.baseURL.absoluteString,
            "https://api.x.ai/v1"
        )
        XCTAssertEqual(AIProvider.xai.displayName, "xAI (Grok)")
        XCTAssertTrue(AIProvider.xai.usesOpenAICompatibleChatCompletions)
        XCTAssertTrue(AIProvider.xai.supportsReasoningEffort)
    }

    func testOpenRouterBaseURLAndCompatibility() {
        XCTAssertEqual(
            AIProvider.openrouter.baseURL.absoluteString,
            "https://openrouter.ai/api/v1"
        )
        XCTAssertEqual(AIProvider.openrouter.displayName, "OpenRouter")
        XCTAssertTrue(AIProvider.openrouter.usesOpenAICompatibleChatCompletions)
        XCTAssertTrue(AIProvider.openai.usesOpenAICompatibleChatCompletions)
        XCTAssertFalse(AIProvider.claude.usesOpenAICompatibleChatCompletions)
    }
}
