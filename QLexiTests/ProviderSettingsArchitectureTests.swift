//
//  ProviderSettingsArchitectureTests.swift
//  QLexiTests
//
//  Tests for AIProviderOptions configuration typing and ProviderConnectionVerifier lifecycle.
//

@testable import QLexi
import XCTest

final class ProviderSettingsArchitectureTests: XCTestCase {
    // MARK: - AIProviderOptions Tests

    func testConfigurationNormalizesProviderSpecificOptions() {
        let openAIConfig = AIServiceConfiguration(
            apiKey: "key",
            provider: .openai,
            model: "gpt-5",
            providerOptions: .openAI(reasoningEffort: "  high  ")
        )
        XCTAssertEqual(openAIConfig.providerOptions, .openAI(reasoningEffort: "high"))
        XCTAssertEqual(openAIConfig.effectiveReasoningEffort, "high")
        XCTAssertNil(openAIConfig.openRouterOptions)
        XCTAssertNil(openAIConfig.geminiThinkingConfigPayload)

        let xAIConfig = AIServiceConfiguration(
            apiKey: "key",
            provider: .xai,
            model: "grok-4.7",
            providerOptions: .xAI(reasoningEffort: "  low  ")
        )
        XCTAssertEqual(xAIConfig.providerOptions, .xAI(reasoningEffort: "low"))
        XCTAssertEqual(xAIConfig.effectiveReasoningEffort, "low")
        XCTAssertNil(xAIConfig.openRouterOptions)
        XCTAssertNil(xAIConfig.geminiThinkingConfigPayload)

        let openRouterConfig = AIServiceConfiguration(
            apiKey: "key",
            provider: .openrouter,
            model: "openai/gpt-5",
            providerOptions: .openRouter(
                options: OpenRouterRequestOptions(
                    routingMode: .nitro,
                    preferredProviders: ["groq"]
                ),
                reasoningEffort: "  medium  "
            )
        )
        XCTAssertEqual(openRouterConfig.openRouterOptions?.routingMode, .nitro)
        XCTAssertEqual(openRouterConfig.openRouterOptions?.preferredProviders, ["groq"])
        XCTAssertEqual(openRouterConfig.effectiveReasoningEffort, "medium")

        let geminiConfig = AIServiceConfiguration(
            apiKey: "key",
            provider: .gemini,
            providerOptions: .gemini(thinkingConfig: "  auto  ")
        )
        XCTAssertEqual(geminiConfig.geminiThinkingConfig, "auto")
        XCTAssertEqual(geminiConfig.geminiThinkingConfigPayload?["thinkingBudget"] as? Int, -1)
        XCTAssertNil(geminiConfig.effectiveReasoningEffort)
    }

    func testConvenienceInitializerDropsOptionsUnsupportedByProvider() {
        let claudeConfig = AIServiceConfiguration(
            apiKey: "key",
            provider: .claude,
            openRouterOptions: OpenRouterRequestOptions(routingMode: .floor),
            reasoningEffort: "high",
            geminiThinkingConfig: "auto"
        )
        XCTAssertEqual(claudeConfig.providerOptions, .none)
        XCTAssertNil(claudeConfig.openRouterOptions)
        XCTAssertNil(claudeConfig.effectiveReasoningEffort)
        XCTAssertNil(claudeConfig.geminiThinkingConfigPayload)

        let blankEffortConfig = AIServiceConfiguration(
            apiKey: "key",
            provider: .openai,
            providerOptions: .openAI(reasoningEffort: "   ")
        )
        XCTAssertEqual(blankEffortConfig.providerOptions, .openAI(reasoningEffort: nil))
        XCTAssertNil(blankEffortConfig.effectiveReasoningEffort)
    }

    // MARK: - ProviderConnectionVerifier Tests

    @MainActor
    func testVerifierTransitionsToConnectedOnSuccess() async {
        let checker = AIProviderConnectionChecker(
            modelFetcher: StubModelFetcher(result: .success(["gpt-4o", "gpt-4o-mini"]))
        )
        let verifier = ProviderConnectionVerifier(checker: checker)
        var connectedStates: [Bool] = []
        var observedStates: [ProviderConnectionViewState] = []

        let task = verifier.verify(
            provider: .openai,
            apiKey: "  sk-test  ",
            onConnectedChanged: { connectedStates.append($0) },
            onStateChanged: { state, _ in observedStates.append(state) }
        )
        await task.value

        XCTAssertEqual(observedStates, [.checking, .connected])
        XCTAssertEqual(connectedStates, [true])
        XCTAssertEqual(verifier.state, .connected)
        XCTAssertFalse(verifier.isBusy)
        XCTAssertNotNil(verifier.message)
    }

    @MainActor
    func testVerifierTransitionsToFailedOnError() async {
        let checker = AIProviderConnectionChecker(
            modelFetcher: StubModelFetcher(result: .failure(AIServiceError.invalidAPIKey))
        )
        let verifier = ProviderConnectionVerifier(checker: checker)
        var connectedStates: [Bool] = []
        var observedStates: [ProviderConnectionViewState] = []

        let task = verifier.verify(
            provider: .openrouter,
            apiKey: "sk-bad",
            onConnectedChanged: { connectedStates.append($0) },
            onStateChanged: { state, _ in observedStates.append(state) }
        )
        await task.value

        XCTAssertEqual(observedStates, [.checking, .failed])
        XCTAssertEqual(connectedStates, [false])
        XCTAssertEqual(verifier.state, .failed)
        XCTAssertEqual(verifier.message, AIServiceError.invalidAPIKey.localizedDescription)
    }

    @MainActor
    func testVerifierReportFailureAndResetUpdateState() {
        let verifier = ProviderConnectionVerifier()
        var lastState: ProviderConnectionViewState?
        var lastMessage: String?

        verifier.reportFailure(ProviderSettingsErrorMessage.keychainSaveFailed) { state, message in
            lastState = state
            lastMessage = message
        }
        XCTAssertEqual(verifier.state, .failed)
        XCTAssertEqual(lastState, .failed)
        XCTAssertEqual(lastMessage, ProviderSettingsErrorMessage.keychainSaveFailed)

        verifier.reset { state, message in
            lastState = state
            lastMessage = message
        }
        XCTAssertEqual(verifier.state, .idle)
        XCTAssertNil(verifier.message)
        XCTAssertEqual(lastState, .idle)
        XCTAssertNil(lastMessage)
    }

    @MainActor
    func testVerifierCancelSuppressesStaleCompletion() async {
        let checker = AIProviderConnectionChecker(
            modelFetcher: DelayedModelFetcher(delayNanoseconds: 200_000_000)
        )
        let verifier = ProviderConnectionVerifier(checker: checker)
        var connectedCallbacks = 0

        let task = verifier.verify(
            provider: .openai,
            apiKey: "sk-test",
            onConnectedChanged: { _ in connectedCallbacks += 1 },
            onStateChanged: { _, _ in }
        )
        verifier.cancel()
        await task.value

        XCTAssertEqual(connectedCallbacks, 0)
    }
}

// MARK: - Test Doubles

private struct StubModelFetcher: AIProviderModelFetching {
    let result: Result<[String], Error>

    func fetchModels(provider: AIProvider, apiKey: String, customBaseURL: URL?) async throws -> [String] {
        try result.get()
    }
}

private struct DelayedModelFetcher: AIProviderModelFetching {
    let delayNanoseconds: UInt64

    func fetchModels(provider: AIProvider, apiKey: String, customBaseURL: URL?) async throws -> [String] {
        try await Task.sleep(nanoseconds: delayNanoseconds)
        return ["gpt-4o"]
    }
}
