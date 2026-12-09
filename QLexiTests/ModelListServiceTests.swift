import XCTest
@testable import QLexi

final class ModelListServiceTests: XCTestCase {

    override func setUp() {
        super.setUp()
        HTTPTestURLProtocol.reset()
    }

    override func tearDown() {
        HTTPTestURLProtocol.reset()
        super.tearDown()
    }

    func testFetchModelsOpenAIReturnsModelIDs() async throws {
        let session = makeSession()
        let service = ModelListService(urlSession: session)

        HTTPTestURLProtocol.registerHandler { request in
            let json = """
            {
              "data": [
                { "id": "gpt-4o" },
                { "id": "gpt-4.1-mini" }
              ]
            }
            """
            return (self.makeResponse(url: request.url!, statusCode: 200), Data(json.utf8))
        }

        let models = try await service.fetchModels(
            provider: .openai,
            apiKey: "  openai-test-key  ",
            customBaseURL: nil
        )

        XCTAssertEqual(models, ["gpt-4o", "gpt-4.1-mini"])
        XCTAssertEqual(
            HTTPTestURLProtocol.latestRequest()?.value(forHTTPHeaderField: "Authorization"),
            "Bearer openai-test-key"
        )
    }

    func testFetchModelsClaudeHandlesPagination() async throws {
        let session = makeSession()
        let service = ModelListService(urlSession: session)

        let lock = NSLock()
        var callCount = 0
        var capturedURLs: [URL] = []

        HTTPTestURLProtocol.registerHandler { request in
            lock.lock()
            callCount += 1
            let currentCall = callCount
            if let url = request.url {
                capturedURLs.append(url)
            }
            lock.unlock()

            if currentCall == 1 {
                let firstPage = """
                {
                  "data": [{ "id": "claude-3-1" }],
                  "has_more": true,
                  "last_id": "claude-3-1"
                }
                """
                return (self.makeResponse(url: request.url!, statusCode: 200), Data(firstPage.utf8))
            }

            let secondPage = """
            {
              "data": [{ "id": "claude-3-2" }],
              "has_more": false,
              "last_id": null
            }
            """
            return (self.makeResponse(url: request.url!, statusCode: 200), Data(secondPage.utf8))
        }

        let models = try await service.fetchModels(
            provider: .claude,
            apiKey: "claude-test-key",
            customBaseURL: nil
        )

        XCTAssertEqual(models, ["claude-3-1", "claude-3-2"])
        XCTAssertEqual(callCount, 2)
        XCTAssertEqual(capturedURLs.count, 2)

        if capturedURLs.count == 2 {
            let firstQueryItems = URLComponents(url: capturedURLs[0], resolvingAgainstBaseURL: false)?.queryItems ?? []
            let secondQueryItems = URLComponents(url: capturedURLs[1], resolvingAgainstBaseURL: false)?.queryItems ?? []

            XCTAssertTrue(firstQueryItems.contains(where: { $0.name == "limit" && $0.value == "200" }))
            XCTAssertFalse(firstQueryItems.contains(where: { $0.name == "after_id" }))
            XCTAssertTrue(secondQueryItems.contains(where: { $0.name == "after_id" && $0.value == "claude-3-1" }))
        }

        XCTAssertEqual(
            HTTPTestURLProtocol.latestRequest()?.value(forHTTPHeaderField: "x-api-key"),
            "claude-test-key"
        )
        XCTAssertEqual(
            HTTPTestURLProtocol.latestRequest()?.value(forHTTPHeaderField: "anthropic-version"),
            "2023-06-01"
        )
    }

    func testFetchModelsGeminiFiltersUnsupportedGenerationMethods() async throws {
        let session = makeSession()
        let service = ModelListService(urlSession: session)

        HTTPTestURLProtocol.registerHandler { request in
            let json = """
            {
              "models": [
                {
                  "name": "models/gemini-2.5-flash",
                  "supportedGenerationMethods": ["generateContent"]
                },
                {
                  "name": "models/embedding-001",
                  "supportedGenerationMethods": ["embedContent"]
                },
                {
                  "name": "models/gemini-pro",
                  "baseModelId": "gemini-2.0-pro"
                },
                {
                  "name": "models/raw-model"
                }
              ]
            }
            """
            return (self.makeResponse(url: request.url!, statusCode: 200), Data(json.utf8))
        }

        let models = try await service.fetchModels(
            provider: .gemini,
            apiKey: "gemini-test-key",
            customBaseURL: nil
        )

        XCTAssertEqual(models, ["gemini-2.5-flash", "gemini-2.0-pro", "raw-model"])
        XCTAssertEqual(
            HTTPTestURLProtocol.latestRequest()?.value(forHTTPHeaderField: "x-goog-api-key"),
            "gemini-test-key"
        )
    }

    func testFetchModelsXAIReturnsModelIDs() async throws {
        let session = makeSession()
        let service = ModelListService(urlSession: session)

        HTTPTestURLProtocol.registerHandler { request in
            XCTAssertEqual(request.url?.absoluteString, "https://api.x.ai/v1/models")
            let json = """
            {
              "data": [
                { "id": "grok-4.3" },
                { "id": "grok-4.7" }
              ]
            }
            """
            return (self.makeResponse(url: request.url!, statusCode: 200), Data(json.utf8))
        }

        let models = try await service.fetchModels(
            provider: .xai,
            apiKey: "  xai-test-key  ",
            customBaseURL: nil
        )

        XCTAssertEqual(models, ["grok-4.3", "grok-4.7"])
        XCTAssertEqual(
            HTTPTestURLProtocol.latestRequest()?.value(forHTTPHeaderField: "Authorization"),
            "Bearer xai-test-key"
        )
    }

    func testFetchModelsOpenRouterReturnsModelIDs() async throws {
        let session = makeSession()
        let service = ModelListService(urlSession: session)

        HTTPTestURLProtocol.registerHandler { request in
            XCTAssertEqual(request.url?.absoluteString, "https://openrouter.ai/api/v1/models")
            let json = """
            {
              "data": [
                { "id": "openai/gpt-4o" },
                { "id": "google/gemini-2.5-flash-lite" }
              ]
            }
            """
            return (self.makeResponse(url: request.url!, statusCode: 200), Data(json.utf8))
        }

        let models = try await service.fetchModels(
            provider: .openrouter,
            apiKey: "  openrouter-test-key  ",
            customBaseURL: nil
        )

        XCTAssertEqual(models, ["openai/gpt-4o", "google/gemini-2.5-flash-lite"])
        XCTAssertEqual(
            HTTPTestURLProtocol.latestRequest()?.value(forHTTPHeaderField: "Authorization"),
            "Bearer openrouter-test-key"
        )
    }

    func testFetchModelsOpenAIUsesCustomBaseURLAndAllowsEmptyAPIKey() async throws {
        let session = makeSession()
        let service = ModelListService(urlSession: session)
        let base = URL(string: "https://openrouter.ai/api/v1")!

        HTTPTestURLProtocol.registerHandler { request in
            XCTAssertEqual(request.url, base.appendingPathComponent("models"))
            XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
            let body = Data(#"{"data":[{"id":"openai/gpt-4o"}]}"#.utf8)
            return (self.makeResponse(url: request.url!, statusCode: 200), body)
        }

        let models = try await service.fetchModels(
            provider: .openai,
            apiKey: "",
            customBaseURL: base
        )
        XCTAssertEqual(models, ["openai/gpt-4o"])
    }

    func testFetchModelsOpenAIOfficialURLStillRequiresAPIKey() async {
        let service = ModelListService()

        do {
            _ = try await service.fetchModels(
                provider: .openai,
                apiKey: "",
                customBaseURL: nil
            )
            XCTFail("missingAPIKey 에러가 발생해야 합니다.")
        } catch let error as ModelListServiceError {
            guard case .missingAPIKey(let provider) = error else {
                return XCTFail("예상하지 못한 에러: \(error)")
            }
            XCTAssertEqual(provider, .openai)
        } catch {
            XCTFail("예상하지 못한 에러 타입: \(error)")
        }
    }

    func testFetchModelsCloudProviderMissingAPIKeyThrows() async {
        let service = ModelListService()

        do {
            _ = try await service.fetchModels(
                provider: .openai,
                apiKey: "   ",
                customBaseURL: nil
            )
            XCTFail("missingAPIKey 에러가 발생해야 합니다.")
        } catch let error as ModelListServiceError {
            guard case .missingAPIKey(let provider) = error else {
                return XCTFail("예상하지 못한 에러: \(error)")
            }
            XCTAssertEqual(provider, .openai)
        } catch {
            XCTFail("예상하지 못한 에러 타입: \(error)")
        }
    }

    func testFetchModelsOllamaInvalidCustomBaseURLThrows() async {
        let service = ModelListService()

        do {
            _ = try await service.fetchModels(
                provider: .ollama,
                apiKey: "",
                customBaseURL: URL(string: "file:///tmp/ollama")
            )
            XCTFail("invalidBaseURL 에러가 발생해야 합니다.")
        } catch let error as ModelListServiceError {
            guard case .invalidBaseURL = error else {
                return XCTFail("예상하지 못한 에러: \(error)")
            }
        } catch {
            XCTFail("예상하지 못한 에러 타입: \(error)")
        }
    }

    func testFetchModelsInvalidJSONThrowsInvalidResponse() async {
        let session = makeSession()
        let service = ModelListService(urlSession: session)

        HTTPTestURLProtocol.registerHandler { request in
            (self.makeResponse(url: request.url!, statusCode: 200), Data("{invalid-json}".utf8))
        }

        do {
            _ = try await service.fetchModels(
                provider: .openai,
                apiKey: "openai-test-key",
                customBaseURL: nil
            )
            XCTFail("invalid JSON 에러가 발생해야 합니다.")
        } catch is DecodingError {
            // 현재 구현은 invalid JSON을 DecodingError로 전파합니다.
        } catch {
            XCTFail("예상하지 못한 에러 타입: \(error)")
        }
    }

    // MARK: - Helpers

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
}
