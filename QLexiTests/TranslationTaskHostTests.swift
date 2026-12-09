//
//  TranslationTaskHostTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

@MainActor
final class TranslationTaskHostTests: XCTestCase {

    private var host: TestTranslationTaskHost!
    private var mockService: MockAIService!

    override func setUp() async throws {
        try await super.setUp()
        mockService = MockAIService()
        host = TestTranslationTaskHost(service: mockService)
    }

    override func tearDown() async throws {
        host = nil
        mockService = nil
        try await super.tearDown()
    }

    func testCancelDuringStreamingKeepsErrorMessageNilByDefault() async throws {
        await mockService.setStreamingChunks(["a", "b", "c"])
        await mockService.setStreamingChunkDelay(nanoseconds: 150_000_000)
        await mockService.setStreamingChecksCancellation(true)

        host.performStreamingTask { service in
            let stream = try await service.translateStreaming(text: "x", from: "en", to: "ko")
            for await chunk in stream {
                guard !Task.isCancelled else { break }
                self.host.streamingText += chunk
            }
        }

        await waitUntil(timeout: 2.0) { self.host.isStreaming }
        try? await Task.sleep(nanoseconds: 50_000_000)
        host.cancelTranslationTask()
        await waitUntil(timeout: 2.0) { !self.host.isLoading && !self.host.isStreaming }

        XCTAssertNil(host.errorMessage)
    }

    func testCancelCanOptionallySurfaceMessage() async throws {
        await mockService.setStreamingChunks(["a", "b"])
        await mockService.setStreamingChunkDelay(nanoseconds: 150_000_000)
        await mockService.setStreamingChecksCancellation(true)

        host.performStreamingTask(cancellationDisplay: .message("요청이 취소되었습니다.")) { service in
            let stream = try await service.translateStreaming(text: "x", from: "en", to: "ko")
            for await chunk in stream {
                guard !Task.isCancelled else { break }
                self.host.streamingText += chunk
            }
            try Task.checkCancellation()
        }

        await waitUntil(timeout: 2.0) { self.host.isStreaming }
        try? await Task.sleep(nanoseconds: 50_000_000)
        host.cancelTranslationTask()
        await waitUntil(timeout: 2.0) { !self.host.isLoading && !self.host.isStreaming }

        XCTAssertEqual(host.errorMessage, "요청이 취소되었습니다.")
    }

    func testMissingAIServiceSetsAPIKeyMessage() {
        host.aiService = nil
        host.refreshReturnsNil = true

        host.performAsyncTask { _ in }

        XCTAssertEqual(
            host.errorMessage,
            "API 키가 설정되지 않았습니다. 설정에서 API 키를 입력해주세요."
        )
        XCTAssertFalse(host.isLoading)
    }

    private func waitUntil(timeout: TimeInterval, condition: @escaping () -> Bool) async {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() && Date() < deadline {
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
    }
}

// MARK: - Test Host

@MainActor
private final class TestTranslationTaskHost: TranslationTaskHost {
    var aiService: (any AIService)?
    var isLoading = false
    var isStreaming = false
    var errorMessage: String?
    var streamingText = ""
    var currentTask: Task<Void, Never>?
    var activeTaskID: UUID?
    var refreshReturnsNil = false

    private let initialService: (any AIService)?

    init(service: (any AIService)?) {
        self.initialService = service
        self.aiService = service
    }

    func refreshAIService() {
        aiService = refreshReturnsNil ? nil : initialService
    }
}

private extension MockAIService {
    func setStreamingChunks(_ chunks: [String]) {
        streamingChunks = chunks
    }

    func setStreamingChunkDelay(nanoseconds: UInt64) {
        streamingChunkDelayNanoseconds = nanoseconds
    }

    func setStreamingChecksCancellation(_ enabled: Bool) {
        streamingChecksCancellation = enabled
    }
}
