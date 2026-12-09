import XCTest
@testable import QLexi

final class StreamingResponseParserTests: XCTestCase {

    override func setUp() {
        super.setUp()
        SSEStreamingTestURLProtocol.reset()
    }

    override func tearDown() {
        SSEStreamingTestURLProtocol.reset()
        super.tearDown()
    }

    func testParseSSEStreamYieldsChunksAndStopsOnDone() async throws {
        let (session, bytes, _) = try await makeBytes(
            chunks: [
                "event: ping\n",
                "data: {\"text\":\"A\"}\n",
                "data: {\"text\":\"B\"}\n",
                "data: [DONE]\n",
                "data: {\"text\":\"C\"}\n"
            ]
        )

        let stream = StreamingResponseParser.parseSSEStream(
            bytes: bytes,
            providerName: "test-provider"
        ) { json in
            json["text"] as? String
        }

        var received: [String] = []
        for await chunk in stream {
            received.append(chunk)
        }

        _ = session
        XCTAssertEqual(received, ["A", "B"])
    }

    func testParseSSEStreamSkipsMalformedAndNonDataLines() async throws {
        let (session, bytes, _) = try await makeBytes(
            chunks: [
                "event: message\n",
                "data: invalid-json\n",
                "data: {\"text\":\"ok\"}\n",
                "data: [DONE]\n"
            ]
        )

        let stream = StreamingResponseParser.parseSSEStream(
            bytes: bytes,
            providerName: "test-provider"
        ) { json in
            json["text"] as? String
        }

        var received: [String] = []
        for await chunk in stream {
            received.append(chunk)
        }

        _ = session
        XCTAssertEqual(received, ["ok"])
    }

    func testValidateStreamingResponseMaps401ToInvalidAPIKey() async throws {
        let (session, bytes, response) = try await makeBytes(statusCode: 401, chunks: ["{\"error\":\"invalid key\"}"])

        do {
            try await StreamingResponseParser.validateStreamingResponse(response, bytes: bytes)
            XCTFail("invalidAPIKey 에러가 발생해야 합니다.")
        } catch let error as AIServiceError {
            guard case .invalidAPIKey = error else {
                return XCTFail("예상하지 못한 에러: \(error)")
            }
        }
        _ = session
    }

    func testValidateStreamingResponseMaps429ToRateLimitExceeded() async throws {
        let (session, bytes, response) = try await makeBytes(statusCode: 429, chunks: ["{\"error\":\"rate limit\"}"])

        do {
            try await StreamingResponseParser.validateStreamingResponse(response, bytes: bytes)
            XCTFail("rateLimitExceeded 에러가 발생해야 합니다.")
        } catch let error as AIServiceError {
            guard case .rateLimitExceeded = error else {
                return XCTFail("예상하지 못한 에러: \(error)")
            }
        }
        _ = session
    }

    func testValidateStreamingResponseMaps500ToServerErrorWithParsedMessage() async throws {
        let (session, bytes, response) = try await makeBytes(
            statusCode: 500,
            chunks: ["{\"message\":\"서버 오류\"}"]
        )

        do {
            try await StreamingResponseParser.validateStreamingResponse(
                response,
                bytes: bytes,
                parseErrorMessage: { data in
                    guard
                        let object = try? JSONSerialization.jsonObject(with: data) as? [String: String]
                    else {
                        return nil
                    }
                    return object["message"]
                }
            )
            XCTFail("serverError 에러가 발생해야 합니다.")
        } catch let error as AIServiceError {
            guard case .serverError(let statusCode, let message) = error else {
                return XCTFail("예상하지 못한 에러: \(error)")
            }
            XCTAssertEqual(statusCode, 500)
            XCTAssertEqual(message, "서버 오류")
        }
        _ = session
    }

    // MARK: - Helpers

    private func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [SSEStreamingTestURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    private func makeBytes(
        statusCode: Int = 200,
        chunks: [String]
    ) async throws -> (URLSession, URLSession.AsyncBytes, HTTPURLResponse) {
        let session = makeSession()
        SSEStreamingTestURLProtocol.configure(
            statusCode: statusCode,
            chunks: chunks.map { Data($0.utf8) }
        )

        let request = URLRequest(url: URL(string: "https://example.com/stream")!)
        let (bytes, response) = try await session.bytes(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        return (session, bytes, httpResponse)
    }
}
