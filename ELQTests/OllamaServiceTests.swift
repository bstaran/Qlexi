//
//  OllamaServiceTests.swift
//  ELQTests
//

import XCTest
@testable import ELQ

final class OllamaServiceTests: XCTestCase {

    // MARK: - MockURLProtocol

    private final class MockURLProtocol: URLProtocol {
        private enum MockResponse {
            case success(statusCode: Int, data: Data)
            case failure(Error)
        }

        private static let lock = NSLock()
        private static var responses: [String: MockResponse] = [:]

        static func registerSuccess(statusCode: Int = 200, data: Data, for url: URL) {
            lock.lock()
            responses[url.absoluteString] = .success(statusCode: statusCode, data: data)
            lock.unlock()
        }

        static func registerFailure(_ error: Error, for url: URL) {
            lock.lock()
            responses[url.absoluteString] = .failure(error)
            lock.unlock()
        }

        static func reset() {
            lock.lock()
            responses.removeAll()
            lock.unlock()
        }

        private static func takeResponse(for url: URL) -> MockResponse? {
            lock.lock()
            defer { lock.unlock() }
            return responses.removeValue(forKey: url.absoluteString)
        }

        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

        override func startLoading() {
            guard let url = request.url,
                  let mockResponse = MockURLProtocol.takeResponse(for: url) else {
                client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
                return
            }

            switch mockResponse {
            case .success(let statusCode, let data):
                guard let response = HTTPURLResponse(
                    url: url,
                    statusCode: statusCode,
                    httpVersion: nil,
                    headerFields: nil
                ) else {
                    client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
                    return
                }
                client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
                client?.urlProtocol(self, didLoad: data)
                client?.urlProtocolDidFinishLoading(self)
            case .failure(let error):
                client?.urlProtocol(self, didFailWithError: error)
            }
        }

        override func stopLoading() {}
    }

    // MARK: - Helpers

    override func setUp() {
        super.setUp()
        MockURLProtocol.reset()
    }

    override func tearDown() {
        MockURLProtocol.reset()
        super.tearDown()
    }

    private func makeMockSession() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: config)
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
