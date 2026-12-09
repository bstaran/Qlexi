//
//  OpenAIServiceTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

final class OpenAIServiceTests: XCTestCase {

    // MARK: - Properties

    private let endpointURL = URL(string: "https://api.openai.com/v1/chat/completions")!

    // MARK: - Helpers

    override func setUp() {
        super.setUp()
        MockURLProtocol.reset()
        RequestCapturingProtocol.reset()
    }

    override func tearDown() {
        MockURLProtocol.reset()
        RequestCapturingProtocol.reset()
        super.tearDown()
    }

    private func makeService(apiKey: String = "test-api-key", model: String = "gpt-4o") -> OpenAIService {
        let config = AIServiceConfiguration(
            apiKey: apiKey,
            provider: .openai,
            model: model,
            maxTokens: 4096,
            temperature: 0.7
        )
        return OpenAIService(configuration: config, session: makeMockSession())
    }

    private func makeSuccessResponse(content: String) -> Data {
        let json: [String: Any] = [
            "choices": [
                [
                    "message": [
                        "role": "assistant",
                        "content": content
                    ]
                ]
            ]
        ]
        return try! JSONSerialization.data(withJSONObject: json)
    }

    private func makeErrorResponse(statusCode: Int, data: Data = Data()) {
        MockURLProtocol.registerSuccess(statusCode: statusCode, data: data, for: endpointURL)
    }

    // MARK: - Success Cases

    func testTranslateSuccess() async throws {
        MockURLProtocol.registerSuccess(
            data: makeSuccessResponse(content: "안녕하세요"),
            for: endpointURL
        )

        let service = makeService()
        let result = try await service.translate(text: "Hello", from: "en", to: "ko")

        XCTAssertEqual(result, "안녕하세요")
    }

    func testExplainSuccess() async throws {
        MockURLProtocol.registerSuccess(
            data: makeSuccessResponse(content: "설명입니다"),
            for: endpointURL
        )

        let service = makeService()
        let result = try await service.explain(text: "Hello")

        XCTAssertEqual(result, "설명입니다")
    }

    func testChatSuccess() async throws {
        MockURLProtocol.registerSuccess(
            data: makeSuccessResponse(content: "AI 응답"),
            for: endpointURL
        )

        let service = makeService()
        let messages = [
            Message(role: .user, content: "Hello")
        ]
        let result = try await service.chat(messages: messages)

        XCTAssertEqual(result, "AI 응답")
    }

    // MARK: - Error Cases

    func testInvalidAPIKey() async throws {
        makeErrorResponse(statusCode: 401)

        let service = makeService()
        do {
            _ = try await service.translate(text: "Hello", from: "en", to: "ko")
            XCTFail("Expected invalidAPIKey error")
        } catch let error as AIServiceError {
            if case .invalidAPIKey = error {
                // Expected
            } else {
                XCTFail("Expected invalidAPIKey, got \(error)")
            }
        }
    }

    func testRateLimitError() async throws {
        makeErrorResponse(statusCode: 429)

        let service = makeService()
        do {
            _ = try await service.translate(text: "Hello", from: "en", to: "ko")
            XCTFail("Expected rateLimitExceeded error")
        } catch let error as AIServiceError {
            if case .rateLimitExceeded = error {
                // Expected
            } else {
                XCTFail("Expected rateLimitExceeded, got \(error)")
            }
        }
    }

    func testServerError() async throws {
        let errorData = "{\"error\": \"internal error\"}".data(using: .utf8)!
        MockURLProtocol.registerSuccess(statusCode: 500, data: errorData, for: endpointURL)

        let service = makeService()
        do {
            _ = try await service.translate(text: "Hello", from: "en", to: "ko")
            XCTFail("Expected serverError")
        } catch let error as AIServiceError {
            if case .serverError(let statusCode, _) = error {
                XCTAssertEqual(statusCode, 500)
            } else {
                XCTFail("Expected serverError, got \(error)")
            }
        }
    }

    // MARK: - Header/Format Cases

    func testRequestHeaders() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "response")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "test-key-123",
            provider: .openai,
            model: "gpt-4o",
            maxTokens: 4096,
            temperature: 0.7
        )
        let service = OpenAIService(configuration: config, session: session)

        _ = try await service.chat(messages: [Message(role: .user, content: "test")])

        let captured = RequestCapturingProtocol.capturedRequest
        XCTAssertNotNil(captured)
        XCTAssertEqual(captured?.value(forHTTPHeaderField: "Authorization"), "Bearer test-key-123")
        XCTAssertEqual(captured?.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertEqual(captured?.httpMethod, "POST")
    }

    func testTranslateSendsSystemAndUserMessagesSeparately() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "안녕하세요")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "test-key-123",
            provider: .openai,
            model: "gpt-4o"
        )
        let service = OpenAIService(configuration: config, session: session)

        let result = try await service.translate(text: "Hello", from: "en", to: "ko")
        XCTAssertEqual(result, "안녕하세요")

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let messages = try XCTUnwrap(json["messages"] as? [[String: Any]])

        XCTAssertEqual(messages.count, 2)
        XCTAssertEqual(messages[0]["role"] as? String, "system")
        let systemContent = try XCTUnwrap(messages[0]["content"] as? String)
        XCTAssertTrue(systemContent.hasPrefix("Translate from English (en) to Korean (ko)."))
        XCTAssertEqual(messages[1]["role"] as? String, "user")
        XCTAssertEqual(messages[1]["content"] as? String, "Hello")
        XCTAssertEqual(json["temperature"] as? Double ?? -1, 0.2, accuracy: 0.0001)
    }

    func testChatAndExplainKeepDefaultTemperatureWhileTranslateUsesLowerTemperature() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "ok")
        let session = makeCapturingSession()
        let config = AIServiceConfiguration(
            apiKey: "test-key",
            provider: .openai,
            model: "gpt-4o"
        )
        let service = OpenAIService(configuration: config, session: session)

        _ = try await service.chat(messages: [Message(role: .user, content: "hi")])
        let chatBody = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let chatJSON = try XCTUnwrap(JSONSerialization.jsonObject(with: chatBody) as? [String: Any])
        XCTAssertEqual(chatJSON["temperature"] as? Double ?? -1, 0.7, accuracy: 0.0001)

        _ = try await service.explain(text: "Hello")
        let explainBody = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let explainJSON = try XCTUnwrap(JSONSerialization.jsonObject(with: explainBody) as? [String: Any])
        XCTAssertEqual(explainJSON["temperature"] as? Double ?? -1, 0.7, accuracy: 0.0001)

        _ = try await service.translate(text: "Hello", from: "en", to: "ko")
        let translateBody = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let translateJSON = try XCTUnwrap(JSONSerialization.jsonObject(with: translateBody) as? [String: Any])
        XCTAssertEqual(translateJSON["temperature"] as? Double ?? -1, 0.2, accuracy: 0.0001)
    }

    func testOmitsAuthorizationHeaderWhenAPIKeyEmpty() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "ok")
        let session = makeCapturingSession()

        let customBaseURL = URL(string: "https://local.test/v1")!
        let config = AIServiceConfiguration(
            apiKey: "",
            provider: .openai,
            model: "local-model",
            customBaseURL: customBaseURL
        )
        let service = OpenAIService(configuration: config, session: session)
        _ = try await service.chat(messages: [Message(role: .user, content: "hi")])

        let captured = RequestCapturingProtocol.capturedRequest
        XCTAssertNotNil(captured)
        XCTAssertNil(captured?.value(forHTTPHeaderField: "Authorization"))
    }

    func testXAIUsesXAIEndpointAndReasoningEffortField() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "안녕하세요")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "xai-test-key",
            provider: .xai,
            model: "grok-4.7",
            reasoningEffort: "low"
        )
        let service = OpenAIService(configuration: config, session: session)

        _ = try await service.translate(text: "Hello", from: "en", to: "ko")

        let captured = RequestCapturingProtocol.capturedRequest
        XCTAssertEqual(
            captured?.url?.absoluteString,
            "https://api.x.ai/v1/chat/completions"
        )
        XCTAssertEqual(captured?.value(forHTTPHeaderField: "Authorization"), "Bearer xai-test-key")
        XCTAssertNil(captured?.value(forHTTPHeaderField: "HTTP-Referer"))
        XCTAssertNil(captured?.value(forHTTPHeaderField: "X-OpenRouter-Title"))

        let body = try XCTUnwrap(captured?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["model"] as? String, "grok-4.7")
        XCTAssertEqual(json["reasoning_effort"] as? String, "low")
        XCTAssertNil(json["reasoning"])
        XCTAssertNil(json["temperature"])

        let resolvedProvider = await service.provider
        XCTAssertEqual(resolvedProvider, .xai)
    }

    func testAllProvidersThrowMissingModelWhenModelIsUnsetOrBlank() async {
        let session = makeCapturingSession()

        for provider in AIProvider.allCases {
            for blankModel in [nil, "", "   "] as [String?] {
                RequestCapturingProtocol.reset()
                let config = AIServiceConfiguration(
                    apiKey: "test-key",
                    provider: provider,
                    model: blankModel
                )
                let service: any AIService
                switch provider {
                case .claude:
                    service = ClaudeService(configuration: config, session: session)
                case .openai, .xai, .openrouter:
                    service = OpenAIService(configuration: config, session: session)
                case .gemini:
                    service = GeminiService(configuration: config, session: session)
                case .ollama:
                    service = OllamaService(configuration: config, session: session)
                }

                do {
                    _ = try await service.chat(messages: [Message(role: .user, content: "Hello")])
                    XCTFail("Expected missingModel for \(provider) with model=\(String(describing: blankModel))")
                } catch let error as AIServiceError {
                    guard case .missingModel = error else {
                        return XCTFail("Expected missingModel for \(provider), got \(error)")
                    }
                    XCTAssertNil(
                        RequestCapturingProtocol.capturedRequest,
                        "Should not send network request when model is missing for \(provider)"
                    )
                } catch {
                    XCTFail("Unexpected error for \(provider): \(error)")
                }
            }
        }
    }

    func testXAIWithoutReasoningEffortIncludesTranslationTemperature() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "안녕하세요")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "xai-test-key",
            provider: .xai,
            model: "grok-4.5"
        )
        let service = OpenAIService(configuration: config, session: session)

        _ = try await service.translate(text: "Hello", from: "en", to: "ko")

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["model"] as? String, "grok-4.5")
        XCTAssertNil(json["reasoning_effort"])
        XCTAssertNil(json["reasoning"])
        XCTAssertEqual(json["temperature"] as? Double ?? -1, 0.2, accuracy: 0.0001)
    }

    func testOpenRouterUsesOpenRouterEndpointAndHeaders() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "response")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "or-test-key",
            provider: .openrouter,
            model: "openai/gpt-4o"
        )
        let service = OpenAIService(configuration: config, session: session)

        _ = try await service.chat(messages: [Message(role: .user, content: "test")])

        let captured = RequestCapturingProtocol.capturedRequest
        XCTAssertEqual(
            captured?.url?.absoluteString,
            "https://openrouter.ai/api/v1/chat/completions"
        )
        XCTAssertEqual(captured?.value(forHTTPHeaderField: "Authorization"), "Bearer or-test-key")
        XCTAssertNotNil(captured?.value(forHTTPHeaderField: "HTTP-Referer"))
        XCTAssertNotNil(captured?.value(forHTTPHeaderField: "X-OpenRouter-Title"))

        let resolvedProvider = await service.provider
        XCTAssertEqual(resolvedProvider, .openrouter)
    }

    func testOpenRouterIncludesProviderRoutingBody() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "response")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "or-test-key",
            provider: .openrouter,
            model: "openai/gpt-4o",
            openRouterOptions: OpenRouterRequestOptions(
                routingMode: .nitro,
                preferredProviders: ["groq", "cerebras"]
            )
        )
        let service = OpenAIService(configuration: config, session: session)
        _ = try await service.chat(messages: [Message(role: .user, content: "test")])

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let provider = try XCTUnwrap(json["provider"] as? [String: Any])
        XCTAssertEqual(provider["sort"] as? String, "throughput")
        XCTAssertEqual(provider["only"] as? [String], ["groq", "cerebras"])
        XCTAssertEqual(provider["allow_fallbacks"] as? Bool, false)
        XCTAssertNil(provider["order"])
    }

    // MARK: - Reasoning Effort Cases

    func testReasoningEffortIncludedInRequestBody() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "response")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "test-key",
            provider: .openai,
            model: "gpt-5",
            reasoningEffort: "high"
        )
        let service = OpenAIService(configuration: config, session: session)
        _ = try await service.chat(messages: [Message(role: .user, content: "test")])

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let reasoning = try XCTUnwrap(json["reasoning"] as? [String: Any])
        XCTAssertEqual(reasoning["effort"] as? String, "high")
    }

    func testCustomProviderReasoningEffortSentToCustomBaseURL() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "response")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "test-key",
            provider: .openai,
            model: "codex-model",
            customBaseURL: URL(string: "https://opencodex.example.com/v1")!,
            reasoningEffort: "xhigh"
        )
        let service = OpenAIService(configuration: config, session: session)
        _ = try await service.chat(messages: [Message(role: .user, content: "test")])

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let reasoning = try XCTUnwrap(json["reasoning"] as? [String: Any])
        XCTAssertEqual(reasoning["effort"] as? String, "xhigh")
    }

    func testReasoningEffortTrimsWhitespace() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "response")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "test-key",
            provider: .openai,
            model: "gpt-5",
            reasoningEffort: "  medium  "
        )
        let service = OpenAIService(configuration: config, session: session)
        _ = try await service.chat(messages: [Message(role: .user, content: "test")])

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let reasoning = try XCTUnwrap(json["reasoning"] as? [String: Any])
        XCTAssertEqual(reasoning["effort"] as? String, "medium")
    }

    func testReasoningEffortOmittedWhenBlankOrMissing() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "response")
        let session = makeCapturingSession()

        let blankConfig = AIServiceConfiguration(
            apiKey: "test-key",
            provider: .openai,
            model: "gpt-4o",
            reasoningEffort: "   "
        )
        let service = OpenAIService(configuration: blankConfig, session: session)
        _ = try await service.chat(messages: [Message(role: .user, content: "test")])

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertNil(json["reasoning"])
        XCTAssertEqual(json["temperature"] as? Double ?? -1, 0.7, accuracy: 0.0001)
    }

    func testReasoningEffortOmitsTemperatureInRequestBody() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "안녕하세요")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "test-key",
            provider: .openai,
            model: "custom-reasoning-model",
            reasoningEffort: "high"
        )
        let service = OpenAIService(configuration: config, session: session)
        _ = try await service.translate(text: "Hello", from: "en", to: "ko")

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertNil(json["temperature"])
        let reasoning = try XCTUnwrap(json["reasoning"] as? [String: Any])
        XCTAssertEqual(reasoning["effort"] as? String, "high")
    }

    func testReasoningEffortNoneAllowsTemperatureForGPT5() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "안녕하세요")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "test-key",
            provider: .openai,
            model: "gpt-5.2",
            reasoningEffort: "none"
        )
        let service = OpenAIService(configuration: config, session: session)
        _ = try await service.translate(text: "Hello", from: "en", to: "ko")

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["temperature"] as? Double ?? -1, 0.2, accuracy: 0.0001)
    }

    func testReasoningModelsOmitTemperatureEvenWithoutReasoningEffort() async throws {
        let reasoningModels: [(AIProvider, String)] = [
            (.openai, "o1"),
            (.openai, "o3-mini"),
            (.openai, "o4-mini-2025-04-16"),
            (.openrouter, "openai/o3"),
            (.openai, "gpt-5"),
            (.openrouter, "openai/gpt-5-mini")
        ]

        for (provider, model) in reasoningModels {
            RequestCapturingProtocol.reset()
            RequestCapturingProtocol.responseData = makeSuccessResponse(content: "안녕하세요")
            let session = makeCapturingSession()
            let config = AIServiceConfiguration(
                apiKey: "test-key",
                provider: provider,
                model: model
            )
            let service = OpenAIService(configuration: config, session: session)
            _ = try await service.translate(text: "Hello", from: "en", to: "ko")

            let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
            let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
            XCTAssertNil(json["temperature"], "Expected temperature to be omitted for \(model)")
        }
    }

    func testNonReasoningAndChatModelsIncludeTemperature() async throws {
        let supportedModels: [(AIProvider, String)] = [
            (.openai, "gpt-4o"),
            (.openai, "gpt-5-chat-latest"),
            (.openrouter, "deepseek/deepseek-r1")
        ]

        for (provider, model) in supportedModels {
            RequestCapturingProtocol.reset()
            RequestCapturingProtocol.responseData = makeSuccessResponse(content: "안녕하세요")
            let session = makeCapturingSession()
            let config = AIServiceConfiguration(
                apiKey: "test-key",
                provider: provider,
                model: model
            )
            let service = OpenAIService(configuration: config, session: session)
            _ = try await service.translate(text: "Hello", from: "en", to: "ko")

            let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
            let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
            XCTAssertEqual(
                json["temperature"] as? Double ?? -1,
                0.2,
                accuracy: 0.0001,
                "Expected translation temperature for \(model)"
            )
        }
    }

    func testDecodingError() async throws {
        let invalidJSON = "{\"invalid\": true}".data(using: .utf8)!
        MockURLProtocol.registerSuccess(data: invalidJSON, for: endpointURL)

        let service = makeService()
        do {
            _ = try await service.chat(messages: [Message(role: .user, content: "test")])
            XCTFail("Expected decodingError")
        } catch let error as AIServiceError {
            if case .decodingError = error {
                // Expected
            } else if case .invalidResponse = error {
                // Also acceptable
            } else {
                XCTFail("Expected decodingError or invalidResponse, got \(error)")
            }
        }
    }

    func testCustomBaseURLIsUsedForChatRequest() async throws {
        let customBaseURL = URL(string: "https://proxy.example.com/v1")!
        let customEndpoint = customBaseURL.appendingPathComponent("chat/completions")
        MockURLProtocol.registerSuccess(
            data: makeSuccessResponse(content: "ok"),
            for: customEndpoint
        )

        let config = AIServiceConfiguration(
            apiKey: "test-api-key",
            provider: .openai,
            model: "gpt-4o",
            customBaseURL: customBaseURL
        )
        let service = OpenAIService(configuration: config, session: makeMockSession())
        let result = try await service.chat(messages: [Message(role: .user, content: "hi")])

        XCTAssertEqual(result, "ok")
    }

    func testForbiddenMapsToInvalidAPIKey() async throws {
        makeErrorResponse(statusCode: 403)

        let service = makeService()
        do {
            _ = try await service.chat(messages: [Message(role: .user, content: "hi")])
            XCTFail("Expected invalidAPIKey error")
        } catch let error as AIServiceError {
            guard case .invalidAPIKey = error else {
                return XCTFail("Expected invalidAPIKey, got \(error)")
            }
        }
    }
}
