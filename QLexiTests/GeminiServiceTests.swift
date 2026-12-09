//
//  GeminiServiceTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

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

    // MARK: - Thinking Config Cases

    private func capturedGenerationConfig(
        thinkingConfig rawValue: String?
    ) async throws -> [String: Any] {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "response")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "test-key",
            provider: .gemini,
            model: testModel,
            geminiThinkingConfig: rawValue
        )
        let service = GeminiService(configuration: config, session: session)
        _ = try await service.chat(messages: [Message(role: .user, content: "test")])

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        return try XCTUnwrap(json["generationConfig"] as? [String: Any])
    }

    func testThinkingLevelIncludedInRequestBody() async throws {
        let generationConfig = try await capturedGenerationConfig(thinkingConfig: "high")

        let thinkingConfig = try XCTUnwrap(generationConfig["thinkingConfig"] as? [String: Any])
        XCTAssertEqual(thinkingConfig["thinkingLevel"] as? String, "high")
        XCTAssertNil(thinkingConfig["thinkingBudget"])
    }

    func testThinkingBudgetNumberIncludedInRequestBody() async throws {
        let generationConfig = try await capturedGenerationConfig(thinkingConfig: "1024")

        let thinkingConfig = try XCTUnwrap(generationConfig["thinkingConfig"] as? [String: Any])
        XCTAssertEqual(thinkingConfig["thinkingBudget"] as? Int, 1024)
        XCTAssertNil(thinkingConfig["thinkingLevel"])
    }

    func testThinkingAutoMapsToDynamicBudget() async throws {
        let generationConfig = try await capturedGenerationConfig(thinkingConfig: "auto")

        let thinkingConfig = try XCTUnwrap(generationConfig["thinkingConfig"] as? [String: Any])
        XCTAssertEqual(thinkingConfig["thinkingBudget"] as? Int, -1)
    }

    func testThinkingOffMapsToZeroBudget() async throws {
        let generationConfig = try await capturedGenerationConfig(thinkingConfig: "off")

        let thinkingConfig = try XCTUnwrap(generationConfig["thinkingConfig"] as? [String: Any])
        XCTAssertEqual(thinkingConfig["thinkingBudget"] as? Int, 0)
    }

    func testThinkingConfigOmittedWhenBlankOrInvalid() async throws {
        let blankGenerationConfig = try await capturedGenerationConfig(thinkingConfig: "   ")
        XCTAssertNil(blankGenerationConfig["thinkingConfig"])

        let invalidGenerationConfig = try await capturedGenerationConfig(thinkingConfig: "not-a-value")
        XCTAssertNil(invalidGenerationConfig["thinkingConfig"])
    }

    func testNilThinkingConfigOmitsThinkingConfigInRequestBody() async throws {
        let generationConfig = try await capturedGenerationConfig(thinkingConfig: nil)
        XCTAssertNil(generationConfig["thinkingConfig"])
    }

    // MARK: - System Instruction Cases

    func testTranslateSendsSystemInstructionSeparatelyFromUserText() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "안녕하세요")
        let session = makeCapturingSession()

        let config = AIServiceConfiguration(
            apiKey: "test-key",
            provider: .gemini,
            model: testModel
        )
        let service = GeminiService(configuration: config, session: session)
        let result = try await service.translate(text: "Hello", from: "en", to: "ko")

        XCTAssertEqual(result, "안녕하세요")

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])

        let systemInstruction = try XCTUnwrap(json["systemInstruction"] as? [String: Any])
        let systemParts = try XCTUnwrap(systemInstruction["parts"] as? [[String: Any]])
        let systemText = try XCTUnwrap(systemParts.first?["text"] as? String)
        XCTAssertTrue(systemText.hasPrefix("Translate from English (en) to Korean (ko)."))
        XCTAssertFalse(systemText.contains("Hello"))

        let contents = try XCTUnwrap(json["contents"] as? [[String: Any]])
        XCTAssertEqual(contents.count, 1)
        XCTAssertEqual(contents[0]["role"] as? String, "user")
        let userParts = try XCTUnwrap(contents[0]["parts"] as? [[String: Any]])
        XCTAssertEqual(userParts.first?["text"] as? String, "Hello")

        let generationConfig = try XCTUnwrap(json["generationConfig"] as? [String: Any])
        XCTAssertEqual(generationConfig["temperature"] as? Double ?? -1, 0.2, accuracy: 0.0001)
    }

    func testChatUsesDefaultTemperature() async throws {
        let generationConfig = try await capturedGenerationConfig(thinkingConfig: nil)
        XCTAssertEqual(generationConfig["temperature"] as? Double ?? -1, 0.7, accuracy: 0.0001)
    }
}
