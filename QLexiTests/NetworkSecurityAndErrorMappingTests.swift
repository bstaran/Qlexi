import XCTest
@testable import QLexi

final class NetworkSecurityAndErrorMappingTests: XCTestCase {

    override func setUp() {
        super.setUp()
        HTTPTestURLProtocol.reset()
    }

    override func tearDown() {
        HTTPTestURLProtocol.reset()
        super.tearDown()
    }

    private func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [HTTPTestURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    private func makeResponse(url: URL, statusCode: Int, headers: [String: String] = [:]) -> HTTPURLResponse {
        HTTPURLResponse(
            url: url,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: headers
        )!
    }

    func testModelListGeminiUsesHeaderInsteadOfURLQuery() async throws {
        let session = makeSession()
        let service = ModelListService(urlSession: session)

        HTTPTestURLProtocol.registerHandler { request in
            let responseJSON = """
            {
              "models": [
                {
                  "name": "models/gemini-2.5-flash",
                  "supportedGenerationMethods": ["generateContent"]
                }
              ]
            }
            """
            let data = Data(responseJSON.utf8)
            return (self.makeResponse(url: request.url!, statusCode: 200), data)
        }

        let models = try await service.fetchModels(
            provider: .gemini,
            apiKey: "gemini-secret-key",
            customBaseURL: nil
        )

        XCTAssertEqual(models, ["gemini-2.5-flash"])

        guard let request = HTTPTestURLProtocol.latestRequest(),
              let url = request.url else {
            return XCTFail("요청이 캡처되지 않았습니다.")
        }

        XCTAssertEqual(request.value(forHTTPHeaderField: "x-goog-api-key"), "gemini-secret-key")
        XCTAssertFalse(url.absoluteString.contains("key="))
    }

    func testGeminiServiceChatUsesHeaderInsteadOfURLQuery() async throws {
        let session = makeSession()
        let configuration = AIServiceConfiguration(
            apiKey: "gemini-secret-key",
            provider: .gemini,
            model: "gemini-2.5-flash-lite"
        )
        let service = GeminiService(configuration: configuration, session: session)

        HTTPTestURLProtocol.registerHandler { request in
            let responseJSON = """
            {
              "candidates": [
                {
                  "content": {
                    "parts": [
                      { "text": "ok" }
                    ]
                  }
                }
              ]
            }
            """
            return (
                self.makeResponse(url: request.url!, statusCode: 200),
                Data(responseJSON.utf8)
            )
        }

        let result = try await service.chat(messages: [Message(role: .user, content: "hello")])
        XCTAssertEqual(result, "ok")

        guard let request = HTTPTestURLProtocol.latestRequest(),
              let url = request.url else {
            return XCTFail("요청이 캡처되지 않았습니다.")
        }

        XCTAssertEqual(request.value(forHTTPHeaderField: "x-goog-api-key"), "gemini-secret-key")
        XCTAssertFalse(url.absoluteString.contains("key="))
    }

    func testOpenAIServiceMaps401ToInvalidAPIKey() async throws {
        let session = makeSession()
        let configuration = AIServiceConfiguration(
            apiKey: "bad-key",
            provider: .openai,
            model: "gpt-4o"
        )
        let service = OpenAIService(configuration: configuration, session: session)

        HTTPTestURLProtocol.registerHandler { request in
            (
                self.makeResponse(url: request.url!, statusCode: 401),
                Data("{}".utf8)
            )
        }

        do {
            _ = try await service.chat(messages: [Message(role: .user, content: "test")])
            XCTFail("invalidAPIKey 에러가 발생해야 합니다.")
        } catch let error as AIServiceError {
            guard case .invalidAPIKey = error else {
                return XCTFail("예상하지 못한 에러: \(error)")
            }
        }
    }

    func testClaudeServiceMaps429ToRateLimitExceeded() async throws {
        let session = makeSession()
        let configuration = AIServiceConfiguration(
            apiKey: "test-key",
            provider: .claude,
            model: "claude-sonnet-4-20250514"
        )
        let service = ClaudeService(configuration: configuration, session: session)

        HTTPTestURLProtocol.registerHandler { request in
            (
                self.makeResponse(url: request.url!, statusCode: 429),
                Data("{}".utf8)
            )
        }

        do {
            _ = try await service.chat(messages: [Message(role: .user, content: "test")])
            XCTFail("rateLimitExceeded 에러가 발생해야 합니다.")
        } catch let error as AIServiceError {
            guard case .rateLimitExceeded = error else {
                return XCTFail("예상하지 못한 에러: \(error)")
            }
        }
    }

    func testGeminiServiceMaps403ToInvalidAPIKey() async throws {
        let session = makeSession()
        let configuration = AIServiceConfiguration(
            apiKey: "bad-key",
            provider: .gemini,
            model: "gemini-2.5-flash-lite"
        )
        let service = GeminiService(configuration: configuration, session: session)

        HTTPTestURLProtocol.registerHandler { request in
            (
                self.makeResponse(url: request.url!, statusCode: 403),
                Data("{\"error\":{\"message\":\"denied\"}}".utf8)
            )
        }

        do {
            _ = try await service.chat(messages: [Message(role: .user, content: "test")])
            XCTFail("invalidAPIKey 에러가 발생해야 합니다.")
        } catch let error as AIServiceError {
            guard case .invalidAPIKey = error else {
                return XCTFail("예상하지 못한 에러: \(error)")
            }
        }
    }
}
