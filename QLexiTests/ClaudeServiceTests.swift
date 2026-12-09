//
//  ClaudeServiceTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

final class ClaudeServiceTests: XCTestCase {

    // MARK: - Properties

    private let endpointURL = URL(string: "https://api.anthropic.com/v1/messages")!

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

    private func makeService(apiKey: String = "test-api-key", model: String = "claude-sonnet-4-20250514") -> ClaudeService {
        let config = AIServiceConfiguration(
            apiKey: apiKey,
            provider: .claude,
            model: model,
            maxTokens: 4096,
            temperature: 0.7
        )
        return ClaudeService(configuration: config, session: makeMockSession())
    }

    private func makeSuccessResponse(content: String) -> Data {
        let json: [String: Any] = [
            "content": [
                [
                    "type": "text",
                    "text": content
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
            provider: .claude,
            model: "claude-sonnet-4-20250514",
            maxTokens: 4096,
            temperature: 0.7
        )
        let service = ClaudeService(configuration: config, session: session)

        _ = try await service.chat(messages: [Message(role: .user, content: "test")])

        let captured = RequestCapturingProtocol.capturedRequest
        XCTAssertNotNil(captured)
        XCTAssertEqual(captured?.value(forHTTPHeaderField: "x-api-key"), "test-key-123")
        XCTAssertEqual(captured?.value(forHTTPHeaderField: "anthropic-version"), "2023-06-01")
        XCTAssertEqual(captured?.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertEqual(captured?.httpMethod, "POST")
    }

    func testTranslateSendsSystemPromptSeparatelyFromUserMessage() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "안녕하세요")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "test-key-123",
            provider: .claude,
            model: "claude-sonnet-4-20250514"
        )
        let service = ClaudeService(configuration: config, session: session)

        let result = try await service.translate(text: "Hello", from: "auto", to: "ko")
        XCTAssertEqual(result, "안녕하세요")

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])

        let system = try XCTUnwrap(json["system"] as? String)
        XCTAssertTrue(system.hasPrefix("Translate into Korean (ko)."))
        XCTAssertFalse(system.contains("Hello"))

        let messages = try XCTUnwrap(json["messages"] as? [[String: Any]])
        XCTAssertEqual(messages.count, 1)
        XCTAssertEqual(messages[0]["role"] as? String, "user")
        XCTAssertEqual(messages[0]["content"] as? String, "Hello")
        XCTAssertEqual(json["temperature"] as? Double ?? -1, 0.2, accuracy: 0.0001)
    }

    func testChatUsesDefaultTemperature() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "response")
        let session = makeCapturingSession()
        let config = AIServiceConfiguration(
            apiKey: "test-key-123",
            provider: .claude,
            model: "claude-sonnet-4-20250514"
        )
        let service = ClaudeService(configuration: config, session: session)

        _ = try await service.chat(messages: [Message(role: .user, content: "hi")])

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["temperature"] as? Double ?? -1, 0.7, accuracy: 0.0001)
    }

    func testCustomBaseURLIsUsedForChatRequest() async throws {
        let customBaseURL = URL(string: "https://proxy.example.com/v1")!
        let customEndpoint = customBaseURL.appendingPathComponent("messages")
        MockURLProtocol.registerSuccess(
            data: makeSuccessResponse(content: "ok"),
            for: customEndpoint
        )

        let config = AIServiceConfiguration(
            apiKey: "test-api-key",
            provider: .claude,
            model: "claude-sonnet-4-20250514",
            customBaseURL: customBaseURL
        )
        let service = ClaudeService(configuration: config, session: makeMockSession())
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
}
