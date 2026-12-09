//
//  OllamaServiceTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

final class OllamaServiceTests: XCTestCase {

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

    private func makeService(customBaseURL: URL? = nil, session: URLSession? = nil) -> OllamaService {
        let config = AIServiceConfiguration(
            apiKey: "",
            provider: .ollama,
            model: "llama2",
            maxTokens: 4096,
            temperature: 0.7,
            customBaseURL: customBaseURL
        )
        return OllamaService(configuration: config, session: session ?? makeMockSession())
    }

    private func makeIsolatedBaseURL() -> URL {
        return URL(string: "http://mock-\(UUID().uuidString).local:11434")!
    }

    private func endpointURL(for baseURL: URL) -> URL {
        return baseURL.appendingPathComponent("v1/chat/completions")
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

    // MARK: - Success Cases

    func testTranslateSuccess() async throws {
        let baseURL = makeIsolatedBaseURL()
        MockURLProtocol.registerSuccess(
            data: makeSuccessResponse(content: "안녕하세요"),
            for: endpointURL(for: baseURL)
        )

        let service = makeService(customBaseURL: baseURL)
        let result = try await service.translate(text: "Hello", from: "en", to: "ko")

        XCTAssertEqual(result, "안녕하세요")
    }

    func testTranslateSendsSystemAndUserMessagesSeparately() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "안녕하세요")
        let session = makeCapturingSession()
        let service = makeService(customBaseURL: makeIsolatedBaseURL(), session: session)

        let result = try await service.translate(text: "Hello", from: "auto", to: "ko")
        XCTAssertEqual(result, "안녕하세요")

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let messages = try XCTUnwrap(json["messages"] as? [[String: Any]])

        XCTAssertEqual(messages.count, 2)
        XCTAssertEqual(messages[0]["role"] as? String, "system")
        let systemContent = try XCTUnwrap(messages[0]["content"] as? String)
        XCTAssertTrue(systemContent.hasPrefix("Translate into Korean (ko)."))
        XCTAssertEqual(messages[1]["role"] as? String, "user")
        XCTAssertEqual(messages[1]["content"] as? String, "Hello")
        XCTAssertEqual(json["temperature"] as? Double ?? -1, 0.2, accuracy: 0.0001)
    }

    func testChatUsesDefaultTemperature() async throws {
        RequestCapturingProtocol.responseData = makeSuccessResponse(content: "응답")
        let session = makeCapturingSession()
        let service = makeService(customBaseURL: makeIsolatedBaseURL(), session: session)

        _ = try await service.chat(messages: [Message(role: .user, content: "Hello")])

        let body = try XCTUnwrap(RequestCapturingProtocol.capturedRequest?.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        XCTAssertEqual(json["temperature"] as? Double ?? -1, 0.7, accuracy: 0.0001)
    }

    func testExplainSuccess() async throws {
        let baseURL = makeIsolatedBaseURL()
        MockURLProtocol.registerSuccess(
            data: makeSuccessResponse(content: "설명입니다"),
            for: endpointURL(for: baseURL)
        )

        let service = makeService(customBaseURL: baseURL)
        let result = try await service.explain(text: "Hello")

        XCTAssertEqual(result, "설명입니다")
    }

    func testChatSuccess() async throws {
        let baseURL = makeIsolatedBaseURL()
        MockURLProtocol.registerSuccess(
            data: makeSuccessResponse(content: "AI 응답"),
            for: endpointURL(for: baseURL)
        )

        let service = makeService(customBaseURL: baseURL)
        let messages = [
            Message(
                id: UUID(),
                role: .user,
                content: "Hello",
                timestamp: Date()
            )
        ]
        let result = try await service.chat(messages: messages)

        XCTAssertEqual(result, "AI 응답")
    }

    // MARK: - Custom URL

    func testCustomBaseURL() async throws {
        let customURL = URL(string: "http://192.168.1.100:11434")
        let config = AIServiceConfiguration(
            apiKey: "",
            provider: .ollama,
            model: "llama2",
            maxTokens: 4096,
            temperature: 0.7,
            customBaseURL: customURL
        )
        let service = OllamaService(configuration: config)

        XCTAssertNotNil(service)
    }

    // MARK: - Error Cases

    func testInvalidURL() async throws {
        let baseURL = makeIsolatedBaseURL()
        MockURLProtocol.registerFailure(
            URLError(.cannotConnectToHost),
            for: endpointURL(for: baseURL)
        )
        let service = makeService(customBaseURL: baseURL)

        do {
            _ = try await service.chat(messages: [])
            XCTFail("Expected error for invalid URL")
        } catch {
            XCTAssertTrue(error is AIServiceError)
        }
    }
}
