//
//  AIProviderTests.swift
//  ELQTests
//

@testable import ELQ
import XCTest

final class AIProviderTests: XCTestCase {
    func testSettingsSelectableProvidersMatchSupportedProviders() {
        XCTAssertEqual(AIProvider.settingsSelectableProviders, [.claude, .openai, .gemini, .ollama])
        XCTAssertEqual(AIProvider.settingsSelectableProviders, AIProvider.allCases)
    }
}
