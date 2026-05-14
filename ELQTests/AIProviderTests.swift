//
//  AIProviderTests.swift
//  ELQTests
//

@testable import ELQ
import XCTest

final class AIProviderTests: XCTestCase {
    func testSettingsSelectableProvidersExcludeCodex() {
        XCTAssertEqual(AIProvider.settingsSelectableProviders, [.claude, .openai, .gemini, .ollama])
        XCTAssertFalse(AIProvider.settingsSelectableProviders.contains(.codex))
    }
}
