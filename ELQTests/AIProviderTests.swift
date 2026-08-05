//
//  AIProviderTests.swift
//  ELQTests
//

@testable import ELQ
import XCTest

final class AIProviderTests: XCTestCase {
    func testSettingsSelectableProvidersMatchSupportedProviders() {
        XCTAssertEqual(
            AIProvider.settingsSelectableProviders,
            [.claude, .openai, .openrouter, .gemini, .ollama]
        )
        XCTAssertEqual(AIProvider.settingsSelectableProviders, AIProvider.allCases)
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
