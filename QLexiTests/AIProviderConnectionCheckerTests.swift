//
//  AIProviderConnectionCheckerTests.swift
//  QLexiTests
//

@testable import QLexi
import XCTest

final class AIProviderConnectionCheckerTests: XCTestCase {
    // MARK: - Tests

    func testConnectReturnsSuccessMessageWithFetchedModelCount() async throws {
        let fetcher = MockProviderModelFetcher(result: .success(["gpt-4o", "gpt-4.1-mini"]))
        let checker = AIProviderConnectionChecker(modelFetcher: fetcher)

        let result = try await checker.connect(
            provider: .openai,
            apiKey: "  openai-test-key  ",
            customBaseURL: nil
        )

        XCTAssertEqual(result.provider, .openai)
        XCTAssertEqual(result.modelCount, 2)
        XCTAssertEqual(result.message, "OpenAI 연결이 완료되었습니다. 사용 가능한 모델 2개를 확인했습니다.")
        let invocation = await fetcher.firstInvocation()
        XCTAssertEqual(invocation?.provider, .openai)
        XCTAssertEqual(invocation?.apiKey, "openai-test-key")
    }

    func testConnectRejectsMissingAPIKeyForCloudProvider() async {
        let fetcher = MockProviderModelFetcher(result: .success(["gpt-4o"]))
        let checker = AIProviderConnectionChecker(modelFetcher: fetcher)

        do {
            _ = try await checker.connect(provider: .claude, apiKey: "   ", customBaseURL: nil)
            XCTFail("API 키 누락 에러가 발생해야 합니다.")
        } catch let error as AIProviderConnectionError {
            guard case .missingAPIKey(let provider) = error else {
                return XCTFail("missingAPIKey가 필요하지만 \(error)가 발생했습니다.")
            }
            XCTAssertEqual(provider, .claude)
            XCTAssertEqual(error.errorDescription, "Claude API 키를 입력한 뒤 저장해 주세요.")
        } catch {
            XCTFail("예상하지 못한 에러 타입: \(error)")
        }
    }

    func testConnectVerifiesXAIAndRejectsMissingAPIKey() async throws {
        let fetcher = MockProviderModelFetcher(result: .success(["grok-4.3", "grok-4.7"]))
        let checker = AIProviderConnectionChecker(modelFetcher: fetcher)

        let result = try await checker.connect(
            provider: .xai,
            apiKey: "  xai-test-key  ",
            customBaseURL: nil
        )
        XCTAssertEqual(result.provider, .xai)
        XCTAssertEqual(result.modelCount, 2)
        let invocation = await fetcher.firstInvocation()
        XCTAssertEqual(invocation?.provider, .xai)
        XCTAssertEqual(invocation?.apiKey, "xai-test-key")

        do {
            _ = try await checker.connect(provider: .xai, apiKey: "   ", customBaseURL: nil)
            XCTFail("Expected missingAPIKey error for xAI")
        } catch let error as AIProviderConnectionError {
            guard case .missingAPIKey(let provider) = error else {
                return XCTFail("Expected missingAPIKey, got \(error)")
            }
            XCTAssertEqual(provider, .xai)
        }
    }

    func testConnectAllowsEmptyAPIKeyForOpenAIWhenCustomBaseURLProvided() async throws {
        let fetcher = MockProviderModelFetcher(result: .success(["gpt-4o"]))
        let checker = AIProviderConnectionChecker(modelFetcher: fetcher)

        let result = try await checker.connect(
            provider: .openai,
            apiKey: "   ",
            customBaseURL: URL(string: "https://example.com/v1")
        )

        XCTAssertEqual(result.provider, .openai)
        XCTAssertEqual(result.modelCount, 1)
        let invocation = await fetcher.firstInvocation()
        XCTAssertEqual(invocation?.provider, .openai)
        XCTAssertEqual(invocation?.apiKey, "")
        XCTAssertEqual(invocation?.customBaseURL, URL(string: "https://example.com/v1"))
    }

    func testConnectAllowsOllamaWithoutAPIKey() async throws {
        let fetcher = MockProviderModelFetcher(result: .success(["llama3.2"]))
        let checker = AIProviderConnectionChecker(modelFetcher: fetcher)

        let result = try await checker.connect(provider: .ollama, apiKey: "", customBaseURL: nil)

        XCTAssertEqual(result.provider, .ollama)
        XCTAssertEqual(result.modelCount, 1)
    }

    func testConnectRejectsEmptyModelList() async {
        let fetcher = MockProviderModelFetcher(result: .success([]))
        let checker = AIProviderConnectionChecker(modelFetcher: fetcher)

        do {
            _ = try await checker.connect(provider: .gemini, apiKey: "gemini-test-key", customBaseURL: nil)
            XCTFail("빈 모델 목록 에러가 발생해야 합니다.")
        } catch let error as AIProviderConnectionError {
            guard case .noModels(let provider) = error else {
                return XCTFail("noModels가 필요하지만 \(error)가 발생했습니다.")
            }
            XCTAssertEqual(provider, .gemini)
        } catch {
            XCTFail("예상하지 못한 에러 타입: \(error)")
        }
    }
}

// MARK: - Mock Fetcher

private actor MockProviderModelFetcher: AIProviderModelFetching {
    struct Invocation: Sendable {
        let provider: AIProvider
        let apiKey: String
        let customBaseURL: URL?
    }

    let result: Result<[String], Error>
    private var invocations: [Invocation] = []

    init(result: Result<[String], Error>) {
        self.result = result
    }

    func fetchModels(provider: AIProvider, apiKey: String, customBaseURL: URL?) async throws -> [String] {
        invocations.append(
            Invocation(provider: provider, apiKey: apiKey, customBaseURL: customBaseURL)
        )
        return try result.get()
    }

    func firstInvocation() -> Invocation? {
        invocations.first
    }

    func invocationCount() -> Int {
        invocations.count
    }
}
