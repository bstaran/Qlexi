import XCTest
@testable import ELQ

@MainActor
final class DirectTranslationViewModelTests: XCTestCase {
    private static var retainedViewModelsForStability: [DirectTranslationViewModel] = []

    private var historyService: HistoryService!
    private var tempFileURL: URL!
    private var viewModel: DirectTranslationViewModel!
    private var mockService: MockAIService!

    private var originalEnableStreaming: Any?
    private var originalDirectPrimaryLanguage: Any?
    private var originalDirectSecondaryLanguage: Any?

    private enum StorageKeys {
        static let enableStreaming = "enableStreaming"
        static let directPrimaryLanguage = "directPrimaryLanguage"
        static let directSecondaryLanguage = "directSecondaryLanguage"
    }

    override func setUp() async throws {
        try await super.setUp()

        let tempDirectory = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        tempFileURL = tempDirectory.appendingPathComponent("direct_translation_test_\(UUID().uuidString).json")
        historyService = try HistoryService(customURL: tempFileURL)

        originalEnableStreaming = UserDefaults.standard.object(forKey: StorageKeys.enableStreaming)
        originalDirectPrimaryLanguage = UserDefaults.standard.object(forKey: StorageKeys.directPrimaryLanguage)
        originalDirectSecondaryLanguage = UserDefaults.standard.object(forKey: StorageKeys.directSecondaryLanguage)

        UserDefaults.standard.set("en", forKey: StorageKeys.directPrimaryLanguage)
        UserDefaults.standard.set("en", forKey: StorageKeys.directSecondaryLanguage)

        mockService = MockAIService()
        viewModel = DirectTranslationViewModel(
            historyService: historyService,
            aiServiceFactory: { [mockService] in mockService }
        )
    }

    override func tearDown() async throws {
        restoreUserDefault(StorageKeys.enableStreaming, originalValue: originalEnableStreaming)
        restoreUserDefault(StorageKeys.directPrimaryLanguage, originalValue: originalDirectPrimaryLanguage)
        restoreUserDefault(StorageKeys.directSecondaryLanguage, originalValue: originalDirectSecondaryLanguage)

        if let tempFileURL, FileManager.default.fileExists(atPath: tempFileURL.path) {
            try? FileManager.default.removeItem(at: tempFileURL)
        }

        historyService = nil
        tempFileURL = nil
        viewModel = nil
        mockService = nil

        try await super.tearDown()
    }

    func testTranslateUsesStreamingPathWhenEnabled() async throws {
        UserDefaults.standard.set(true, forKey: StorageKeys.enableStreaming)
        await mockService.setStreamingChunks(["strea", "ming"])

        viewModel.translate(text: "hello")
        await waitForTranslationToComplete(viewModel)

        XCTAssertEqual(viewModel.streamingText, "streaming")
        XCTAssertEqual(viewModel.translatedText, "streaming")
        XCTAssertNil(viewModel.errorMessage)

        let streamingCallCount = await mockService.translateStreamingCallCount
        let nonStreamingCallCount = await mockService.translateCallCount
        XCTAssertEqual(streamingCallCount, 1)
        XCTAssertEqual(nonStreamingCallCount, 0)
    }

    func testTranslateUsesNonStreamingPathWhenDisabled() async throws {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        await mockService.setTranslateResult("non-streaming")

        viewModel.translate(text: "hello")
        await waitForTranslationToComplete(viewModel)

        XCTAssertEqual(viewModel.translatedText, "non-streaming")
        XCTAssertNil(viewModel.errorMessage)

        let streamingCallCount = await mockService.translateStreamingCallCount
        let nonStreamingCallCount = await mockService.translateCallCount
        XCTAssertEqual(streamingCallCount, 0)
        XCTAssertEqual(nonStreamingCallCount, 1)
    }

    func testTranslateSetsMissingAPIKeyMessageWhenServiceCreationFails() {
        UserDefaults.standard.set(true, forKey: StorageKeys.enableStreaming)

        let noServiceViewModel = DirectTranslationViewModel(
            historyService: historyService,
            aiServiceFactory: { nil }
        )
        Self.retainedViewModelsForStability.append(noServiceViewModel)

        noServiceViewModel.translate(text: "hello")

        XCTAssertEqual(noServiceViewModel.errorMessage, "API 키가 설정되지 않았습니다. 설정에서 API 키를 입력해주세요.")
        XCTAssertFalse(noServiceViewModel.isLoading)
        XCTAssertFalse(noServiceViewModel.isStreaming)
    }

    func testTranslateStreamingErrorUsesLocalizedDescription() async throws {
        UserDefaults.standard.set(true, forKey: StorageKeys.enableStreaming)
        await mockService.setError(.rateLimitExceeded)

        viewModel.translate(text: "error case")
        await waitForTranslationToComplete(viewModel)

        XCTAssertEqual(viewModel.errorMessage, AIServiceError.rateLimitExceeded.localizedDescription)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isStreaming)
    }

    func testCancelRequestDuringStreamingClearsFlags() async throws {
        UserDefaults.standard.set(true, forKey: StorageKeys.enableStreaming)
        await mockService.setStreamingChunks(["a", "b", "c"])
        await mockService.setStreamingChunkDelay(nanoseconds: 200_000_000)
        await mockService.setStreamingChecksCancellation(true)

        viewModel.translate(text: "cancel me")
        await waitUntil(timeout: 2.0) { self.viewModel.isStreaming }

        try? await Task.sleep(nanoseconds: 70_000_000)
        viewModel.cancelRequest()
        await waitForTranslationToComplete(viewModel)

        XCTAssertFalse(viewModel.isLoading)
        XCTAssertFalse(viewModel.isStreaming)
        XCTAssertEqual(viewModel.translatedText, "")
    }

    func testTranslateUsesExplicitLanguagesOverDirectPreferences() async {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        UserDefaults.standard.set("ko", forKey: StorageKeys.directPrimaryLanguage)
        UserDefaults.standard.set("en", forKey: StorageKeys.directSecondaryLanguage)
        await mockService.setTranslateResult("번역결과")

        viewModel.translate(text: "Hello", sourceLanguage: "ja", targetLanguage: "ko")
        await waitForTranslationToComplete(viewModel)

        let source = await mockService.lastTranslateSourceLanguage
        let target = await mockService.lastTranslateTargetLanguage
        XCTAssertEqual(source, "ja")
        XCTAssertEqual(target, "ko")
        XCTAssertEqual(viewModel.lastResolvedSourceLanguage, "ja")
        XCTAssertEqual(viewModel.lastResolvedTargetLanguage, "ko")
    }

    // MARK: - Helpers

    private func waitForTranslationToComplete(_ viewModel: DirectTranslationViewModel, timeout: TimeInterval = 3.0) async {
        await waitUntil(timeout: timeout) {
            !viewModel.isLoading && !viewModel.isStreaming
        }
    }

    private func waitUntil(timeout: TimeInterval, condition: @escaping () -> Bool) async {
        let deadline = Date().addingTimeInterval(timeout)

        while !condition() && Date() < deadline {
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
    }

    private func restoreUserDefault(_ key: String, originalValue: Any?) {
        if let originalValue {
            UserDefaults.standard.set(originalValue, forKey: key)
        } else {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }
}

// MARK: - MockAIService Helpers

private extension MockAIService {
    func setTranslateResult(_ result: String) {
        translateResult = result
    }

    func setError(_ error: AIServiceError?) {
        shouldThrowError = error
    }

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
