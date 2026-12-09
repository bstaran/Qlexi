import XCTest
@testable import QLexi

@MainActor
final class ChatViewModelStreamingStateTests: XCTestCase {

    private var viewModel: ChatViewModel!
    private var mockService: MockAIService!

    override func setUp() async throws {
        try await super.setUp()
        mockService = MockAIService()
        viewModel = ChatViewModel(testService: mockService)
        viewModel.enableStreaming = true
    }

    override func tearDown() async throws {
        viewModel = nil
        mockService = nil
        try await super.tearDown()
    }

    func testTranslateStreamingAccumulatesChunksAndFinishesState() async throws {
        await mockService.setStreamingChunks(["스트리밍 ", "번역 ", "완료"])

        viewModel.translate(text: "hello")
        await waitForStreamingCompletion()

        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isStreaming)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(viewModel.streamingText, "스트리밍 번역 완료")
        XCTAssertEqual(viewModel.lastTranslationText, "스트리밍 번역 완료")
        XCTAssertEqual(viewModel.messages.count, 2)
        XCTAssertEqual(viewModel.messages[0].role, .user)
        XCTAssertEqual(viewModel.messages[1].role, .assistant)
        XCTAssertEqual(viewModel.messages[1].content, "스트리밍 번역 완료")

        let streamingCallCount = await mockService.translateStreamingCallCount
        XCTAssertEqual(streamingCallCount, 1)
    }

    func testCancelRequestDuringStreamingDoesNotAppendAssistantMessage() async throws {
        await mockService.setStreamingChunks(["a", "b", "c"])
        await mockService.setStreamingChunkDelay(nanoseconds: 150_000_000)
        await mockService.setStreamingChecksCancellation(true)

        viewModel.translate(text: "cancel me")
        await waitUntil(timeout: 2.0) { self.viewModel.isStreaming }

        try? await Task.sleep(nanoseconds: 50_000_000)
        viewModel.cancelRequest()
        await waitForStreamingCompletion()

        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isStreaming)
        XCTAssertNil(viewModel.currentTask)
        XCTAssertEqual(viewModel.messages.count, 1)
        XCTAssertEqual(viewModel.messages.first?.role, .user)
        XCTAssertNil(viewModel.lastTranslationText)
    }

    func testStreamingErrorSetsErrorMessageAndClearsLoadingFlags() async throws {
        await mockService.setError(.invalidAPIKey)

        viewModel.translate(text: "error case")
        await waitForStreamingCompletion()

        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isStreaming)
        XCTAssertTrue(viewModel.errorMessage?.contains("API 키") ?? false)
        XCTAssertEqual(viewModel.messages.count, 1)
        XCTAssertEqual(viewModel.messages.first?.role, .user)
    }

    func testStreamingWithoutAIServiceSetsMissingAPIKeyMessage() {
        viewModel.aiService = nil

        viewModel.translate(text: "no service")

        XCTAssertEqual(viewModel.messages.count, 1)
        XCTAssertEqual(viewModel.errorMessage, "API 키가 설정되지 않았습니다. 설정에서 API 키를 입력해주세요.")
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isStreaming)
    }

    // MARK: - Helpers

    private func waitForStreamingCompletion(timeout: TimeInterval = 2.0) async {
        await waitUntil(timeout: timeout) {
            !self.viewModel.isLoading && !self.viewModel.isStreaming
        }
    }

    private func waitUntil(timeout: TimeInterval, condition: @escaping () -> Bool) async {
        let deadline = Date().addingTimeInterval(timeout)

        while !condition() && Date() < deadline {
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
    }
}

// MARK: - MockAIService Helpers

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

    func setError(_ error: AIServiceError?) {
        shouldThrowError = error
    }
}
