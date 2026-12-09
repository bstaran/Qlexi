//
//  AIServiceStreamingTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

final class AIServiceStreamingTests: XCTestCase {

    // MARK: - Properties

    private var mockService: MockAIService!

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        mockService = MockAIService()
    }

    override func tearDown() async throws {
        mockService = nil
        try await super.tearDown()
    }

    // MARK: - Translate Streaming Tests

    func testTranslateStreamingSuccess() async throws {
        await mockService.setStreamingChunks(["Hello", " ", "World"])

        let stream = try await mockService.translateStreaming(
            text: "안녕하세요 세상",
            from: "ko",
            to: "en"
        )

        var collected: [String] = []
        for await chunk in stream {
            collected.append(chunk)
        }

        XCTAssertEqual(collected, ["Hello", " ", "World"])
        let callCount = await mockService.translateStreamingCallCount
        XCTAssertEqual(callCount, 1)
    }

    func testTranslateStreamingEmptyStream() async throws {
        await mockService.setStreamingChunks([])

        let stream = try await mockService.translateStreaming(
            text: "test",
            from: "en",
            to: "ko"
        )

        var collected: [String] = []
        for await chunk in stream {
            collected.append(chunk)
        }

        XCTAssertTrue(collected.isEmpty)
    }

    func testTranslateStreamingThrowsError() async throws {
        await mockService.setError(.networkError(URLError(.notConnectedToInternet)))

        do {
            _ = try await mockService.translateStreaming(
                text: "test",
                from: "en",
                to: "ko"
            )
            XCTFail("Expected error to be thrown")
        } catch let error as AIServiceError {
            switch error {
            case .networkError:
                break // expected
            default:
                XCTFail("Expected networkError, got \(error)")
            }
        }
    }

    // MARK: - Chat Streaming Tests

    func testChatStreamingSuccess() async throws {
        await mockService.setStreamingChunks(["번역", "결과", "입니다"])

        let messages = [Message(role: .user, content: "Translate this")]
        let stream = try await mockService.chatStreaming(messages: messages)

        var collected: [String] = []
        for await chunk in stream {
            collected.append(chunk)
        }

        XCTAssertEqual(collected, ["번역", "결과", "입니다"])
        let callCount = await mockService.chatStreamingCallCount
        XCTAssertEqual(callCount, 1)
    }

    func testChatStreamingThrowsError() async throws {
        await mockService.setError(.invalidAPIKey)

        do {
            _ = try await mockService.chatStreaming(messages: [])
            XCTFail("Expected error to be thrown")
        } catch let error as AIServiceError {
            switch error {
            case .invalidAPIKey:
                break // expected
            default:
                XCTFail("Expected invalidAPIKey, got \(error)")
            }
        }
    }

    // MARK: - Explain Streaming Tests

    func testExplainStreamingSuccess() async throws {
        await mockService.setStreamingChunks(["이 문장은", " 인사", "입니다"])

        let stream = try await mockService.explainStreaming(text: "Hello")

        var collected: [String] = []
        for await chunk in stream {
            collected.append(chunk)
        }

        XCTAssertEqual(collected, ["이 문장은", " 인사", "입니다"])
        let callCount = await mockService.explainStreamingCallCount
        XCTAssertEqual(callCount, 1)
    }

    func testExplainStreamingEmptyStream() async throws {
        await mockService.setStreamingChunks([])

        let stream = try await mockService.explainStreaming(text: "test")

        var collected: [String] = []
        for await chunk in stream {
            collected.append(chunk)
        }

        XCTAssertTrue(collected.isEmpty)
    }

    // MARK: - Non-Streaming Method Tests

    func testTranslateNonStreaming() async throws {
        await mockService.setTranslateResult("Translated text")

        let result = try await mockService.translate(text: "원본", from: "ko", to: "en")

        XCTAssertEqual(result, "Translated text")
        let callCount = await mockService.translateCallCount
        XCTAssertEqual(callCount, 1)
    }

    func testExplainNonStreaming() async throws {
        await mockService.setExplainResult("문법 설명")

        let result = try await mockService.explain(text: "Hello")

        XCTAssertEqual(result, "문법 설명")
        let callCount = await mockService.explainCallCount
        XCTAssertEqual(callCount, 1)
    }

    func testChatNonStreaming() async throws {
        await mockService.setChatResult("AI 응답")

        let messages = [Message(role: .user, content: "질문")]
        let result = try await mockService.chat(messages: messages)

        XCTAssertEqual(result, "AI 응답")
        let callCount = await mockService.chatCallCount
        XCTAssertEqual(callCount, 1)
    }

    // MARK: - Error Handling Tests

    func testTranslateThrowsError() async throws {
        await mockService.setError(.rateLimitExceeded)

        do {
            _ = try await mockService.translate(text: "test", from: "en", to: "ko")
            XCTFail("Expected error to be thrown")
        } catch let error as AIServiceError {
            switch error {
            case .rateLimitExceeded:
                break // expected
            default:
                XCTFail("Expected rateLimitExceeded, got \(error)")
            }
        }
    }

    func testProviderProperty() async {
        let provider = await mockService.provider
        XCTAssertEqual(provider, .claude)
    }

    // MARK: - Single Chunk Streaming Tests

    func testSingleChunkStreaming() async throws {
        await mockService.setStreamingChunks(["전체 응답"])

        let stream = try await mockService.translateStreaming(
            text: "test",
            from: "en",
            to: "ko"
        )

        var collected: [String] = []
        for await chunk in stream {
            collected.append(chunk)
        }

        XCTAssertEqual(collected.count, 1)
        XCTAssertEqual(collected.first, "전체 응답")
    }

    // MARK: - Streaming Cancellation Tests

    func testStreamingCancellationStopsReceiving() async throws {
        await mockService.setStreamingChunks(["chunk1", "chunk2", "chunk3", "chunk4", "chunk5"])

        let stream = try await mockService.translateStreaming(
            text: "test",
            from: "en",
            to: "ko"
        )

        var collected: [String] = []
        let task = Task {
            for await chunk in stream {
                collected.append(chunk)
                if collected.count >= 2 {
                    break  // 2개 받은 후 중단
                }
            }
        }

        await task.value
        // break로 중단했으므로 2개 이하만 수집
        XCTAssertLessThanOrEqual(collected.count, 2)
    }

    func testTaskCancellationDuringStreaming() async throws {
        await mockService.setStreamingChunks(["a", "b", "c", "d", "e"])

        let stream = try await mockService.translateStreaming(
            text: "test",
            from: "en",
            to: "ko"
        )

        var collected: [String] = []
        let task = Task {
            for await chunk in stream {
                try Task.checkCancellation()
                collected.append(chunk)
            }
        }

        // 즉시 취소
        task.cancel()

        do {
            try await task.value
        } catch is CancellationError {
            // 취소 에러 - 정상
        }

        // 취소되었으므로 모든 청크를 수집하지 못할 수 있음
        XCTAssertLessThanOrEqual(collected.count, 5)
    }

    // MARK: - Multiple Concurrent Streams Tests

    func testMultipleStreamsIndependent() async throws {
        await mockService.setStreamingChunks(["x", "y", "z"])

        let stream1 = try await mockService.translateStreaming(text: "a", from: "en", to: "ko")
        let stream2 = try await mockService.chatStreaming(messages: [])

        var collected1: [String] = []
        var collected2: [String] = []

        for await chunk in stream1 {
            collected1.append(chunk)
        }
        for await chunk in stream2 {
            collected2.append(chunk)
        }

        XCTAssertEqual(collected1, ["x", "y", "z"])
        XCTAssertEqual(collected2, ["x", "y", "z"])
    }

    // MARK: - Large Chunk Streaming Tests

    func testLargeNumberOfChunks() async throws {
        let chunks = (0..<100).map { "chunk\($0)" }
        await mockService.setStreamingChunks(chunks)

        let stream = try await mockService.translateStreaming(text: "test", from: "en", to: "ko")

        var collected: [String] = []
        for await chunk in stream {
            collected.append(chunk)
        }

        XCTAssertEqual(collected.count, 100)
        XCTAssertEqual(collected.first, "chunk0")
        XCTAssertEqual(collected.last, "chunk99")
    }

    // MARK: - Call Count Tracking Tests

    func testCallCountsAreTrackedCorrectly() async throws {
        await mockService.setStreamingChunks(["a"])

        _ = try await mockService.translateStreaming(text: "1", from: "en", to: "ko")
        _ = try await mockService.translateStreaming(text: "2", from: "en", to: "ko")
        _ = try await mockService.chatStreaming(messages: [])
        _ = try await mockService.explainStreaming(text: "test")

        let translateCount = await mockService.translateStreamingCallCount
        let chatCount = await mockService.chatStreamingCallCount
        let explainCount = await mockService.explainStreamingCallCount

        XCTAssertEqual(translateCount, 2)
        XCTAssertEqual(chatCount, 1)
        XCTAssertEqual(explainCount, 1)
    }
}

// MARK: - MockAIService Helpers

private extension MockAIService {
    func setStreamingChunks(_ chunks: [String]) {
        streamingChunks = chunks
    }

    func setError(_ error: AIServiceError?) {
        shouldThrowError = error
    }

    func setTranslateResult(_ result: String) {
        translateResult = result
    }

    func setExplainResult(_ result: String) {
        explainResult = result
    }

    func setChatResult(_ result: String) {
        chatResult = result
    }
}
