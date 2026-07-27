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
    private var originalOCRTranslationTargetLanguage: Any?

    private enum StorageKeys {
        static let enableStreaming = "enableStreaming"
        static let directPrimaryLanguage = "directPrimaryLanguage"
        static let directSecondaryLanguage = "directSecondaryLanguage"
        static let ocrTranslationTargetLanguage = TranslationPreferences.Keys.ocrTranslationTargetLanguage
    }

    override func setUp() async throws {
        try await super.setUp()

        let tempDirectory = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        tempFileURL = tempDirectory.appendingPathComponent("direct_translation_test_\(UUID().uuidString).json")
        historyService = try HistoryService(customURL: tempFileURL)

        originalEnableStreaming = UserDefaults.standard.object(forKey: StorageKeys.enableStreaming)
        originalDirectPrimaryLanguage = UserDefaults.standard.object(forKey: StorageKeys.directPrimaryLanguage)
        originalDirectSecondaryLanguage = UserDefaults.standard.object(forKey: StorageKeys.directSecondaryLanguage)
        originalOCRTranslationTargetLanguage = UserDefaults.standard.object(
            forKey: StorageKeys.ocrTranslationTargetLanguage
        )

        UserDefaults.standard.set("en", forKey: StorageKeys.directPrimaryLanguage)
        UserDefaults.standard.set("en", forKey: StorageKeys.directSecondaryLanguage)
        UserDefaults.standard.set("ko", forKey: StorageKeys.ocrTranslationTargetLanguage)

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
        restoreUserDefault(
            StorageKeys.ocrTranslationTargetLanguage,
            originalValue: originalOCRTranslationTargetLanguage
        )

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

    // MARK: - OCR Target Language

    func testShowsOCRLanguageControlsOnlyForOCRPurpose() {
        let ocrViewModel = DirectTranslationViewModel(
            historyService: historyService,
            purpose: .ocrTranslation,
            aiServiceFactory: { [mockService] in mockService }
        )
        Self.retainedViewModelsForStability.append(ocrViewModel)

        XCTAssertTrue(ocrViewModel.showsOCRLanguageControls)
        XCTAssertEqual(ocrViewModel.purpose, .ocrTranslation)
        XCTAssertFalse(viewModel.showsOCRLanguageControls)
        XCTAssertEqual(viewModel.purpose, .generalTranslation)
    }

    func testUpdateOCRTargetLanguagePersistsPreferenceAndRetranslates() async {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        UserDefaults.standard.set("ko", forKey: StorageKeys.ocrTranslationTargetLanguage)

        let ocrViewModel = DirectTranslationViewModel(
            historyService: historyService,
            purpose: .ocrTranslation,
            aiServiceFactory: { [mockService] in mockService }
        )
        Self.retainedViewModelsForStability.append(ocrViewModel)

        await mockService.setTranslateResult("첫번역")
        ocrViewModel.translate(text: "Hello", sourceLanguage: "en", targetLanguage: "ko")
        await waitForTranslationToComplete(ocrViewModel)

        await mockService.setTranslateResult("재번역")
        ocrViewModel.updateOCRTargetLanguage("ja")
        await waitForTranslationToComplete(ocrViewModel)

        let preferences = TranslationPreferences(defaults: .standard)
        XCTAssertEqual(preferences.ocrTranslationTargetLanguage, "ja")
        XCTAssertEqual(ocrViewModel.lastResolvedTargetLanguage, "ja")
        XCTAssertEqual(ocrViewModel.translatedText, "재번역")

        let callCount = await mockService.translateCallCount
        let target = await mockService.lastTranslateTargetLanguage
        let source = await mockService.lastTranslateSourceLanguage
        let text = await mockService.lastTranslateText
        XCTAssertEqual(callCount, 2)
        XCTAssertEqual(target, "ja")
        XCTAssertEqual(source, "en")
        XCTAssertEqual(text, "Hello")
    }

    func testUpdateOCRTargetLanguageSkipsRetranslateWhenSameTargetAndPrefsMatch() async {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        UserDefaults.standard.set("ko", forKey: StorageKeys.ocrTranslationTargetLanguage)

        let ocrViewModel = DirectTranslationViewModel(
            historyService: historyService,
            purpose: .ocrTranslation,
            aiServiceFactory: { [mockService] in mockService }
        )
        Self.retainedViewModelsForStability.append(ocrViewModel)

        await mockService.setTranslateResult("번역")
        ocrViewModel.translate(text: "Hello", sourceLanguage: "en", targetLanguage: "ko")
        await waitForTranslationToComplete(ocrViewModel)

        ocrViewModel.updateOCRTargetLanguage("ko")
        await waitForTranslationToComplete(ocrViewModel)

        let callCount = await mockService.translateCallCount
        XCTAssertEqual(callCount, 1)
        XCTAssertEqual(
            TranslationPreferences(defaults: .standard).ocrTranslationTargetLanguage,
            "ko"
        )
    }

    func testUpdateOCRTargetLanguageIsNoOpForGeneralPurpose() async {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        UserDefaults.standard.set("ko", forKey: StorageKeys.ocrTranslationTargetLanguage)

        await mockService.setTranslateResult("일반번역")
        viewModel.translate(text: "Hello", sourceLanguage: "en", targetLanguage: "ko")
        await waitForTranslationToComplete(viewModel)

        viewModel.updateOCRTargetLanguage("ja")
        await waitForTranslationToComplete(viewModel)

        let preferences = TranslationPreferences(defaults: .standard)
        XCTAssertEqual(preferences.ocrTranslationTargetLanguage, "ko")
        XCTAssertEqual(viewModel.lastResolvedTargetLanguage, "ko")

        let callCount = await mockService.translateCallCount
        let target = await mockService.lastTranslateTargetLanguage
        XCTAssertEqual(callCount, 1)
        XCTAssertEqual(target, "ko")
    }

    // MARK: - Helpers

    private func waitForTranslationToComplete(
        _ viewModel: DirectTranslationViewModel,
        timeout: TimeInterval = 3.0,
        file: StaticString = #filePath,
        line: UInt = #line
    ) async {
        await waitUntil(timeout: timeout, file: file, line: line) {
            !viewModel.isLoading && !viewModel.isStreaming
        }
    }

    private func waitUntil(
        timeout: TimeInterval,
        file: StaticString = #filePath,
        line: UInt = #line,
        condition: @escaping () -> Bool
    ) async {
        let deadline = Date().addingTimeInterval(timeout)

        while !condition() && Date() < deadline {
            try? await Task.sleep(nanoseconds: 20_000_000)
        }

        if !condition() {
            XCTFail("Condition not met within \(timeout)s", file: file, line: line)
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
