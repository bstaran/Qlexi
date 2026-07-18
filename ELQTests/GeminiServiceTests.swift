//
//  GeminiServiceTests.swift
//  ELQTests
//

import XCTest
@testable import ELQ

final class GeminiServiceTests: XCTestCase {

    // MARK: - Properties

    private let testModel = "gemini-2.5-flash-lite"

    private var endpointURL: URL {
        URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(testModel):generateContent")!
    }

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

    private func makeService(apiKey: String = "test-api-key", model: String? = nil) -> GeminiService {
        let config = AIServiceConfiguration(
            apiKey: apiKey,
            provider: .gemini,
            model: model ?? testModel,
            maxTokens: 4096,
            temperature: 0.7
        )
        return GeminiService(configuration: config, session: makeMockSession())
    }

    private func makeSuccessResponse(content: String) -> Data {
        let json: [String: Any] = [
            "candidates": [
                [
                    "content": [
                        "parts": [
                            ["text": content]
                        ]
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

    func testForbiddenAlsoMapsToInvalidAPIKey() async throws {
        makeErrorResponse(statusCode: 403)

        let service = makeService()
        do {
            _ = try await service.translate(text: "Hello", from: "en", to: "ko")
            XCTFail("Expected invalidAPIKey error")
        } catch let error as AIServiceError {
            if case .invalidAPIKey = error {
                // Expected: Gemini maps both 401 and 403 to invalidAPIKey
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
        let errorJSON: [String: Any] = [
            "error": ["message": "internal server error"]
        ]
        let errorData = try! JSONSerialization.data(withJSONObject: errorJSON)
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
            provider: .gemini,
            model: testModel,
            maxTokens: 4096,
            temperature: 0.7
        )
        let service = GeminiService(configuration: config, session: session)

        _ = try await service.chat(messages: [Message(role: .user, content: "test")])

        let captured = RequestCapturingProtocol.capturedRequest
        XCTAssertNotNil(captured)
        XCTAssertEqual(captured?.value(forHTTPHeaderField: "x-goog-api-key"), "test-key-123")
        XCTAssertEqual(captured?.value(forHTTPHeaderField: "Content-Type"), "application/json")
        XCTAssertEqual(captured?.httpMethod, "POST")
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
        let customBaseURL = URL(string: "https://proxy.example.com/v1beta")!
        let customEndpoint = URL(
            string: "\(customBaseURL.absoluteString)/models/\(testModel):generateContent"
        )!
        MockURLProtocol.registerSuccess(
            data: makeSuccessResponse(content: "ok"),
            for: customEndpoint
        )

        let config = AIServiceConfiguration(
            apiKey: "test-api-key",
            provider: .gemini,
            model: testModel,
            customBaseURL: customBaseURL
        )
        let service = GeminiService(configuration: config, session: makeMockSession())
        let result = try await service.chat(messages: [Message(role: .user, content: "hi")])

        XCTAssertEqual(result, "ok")
    }
}
