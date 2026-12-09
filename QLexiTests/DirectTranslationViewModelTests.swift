import CoreGraphics
import XCTest
@testable import QLexi

@MainActor
final class DirectTranslationViewModelTests: XCTestCase {
    private static var retainedViewModelsForStability: [DirectTranslationViewModel] = []

    private var historyService: HistoryService!
    private var tempFileURL: URL!
    private var viewModel: DirectTranslationViewModel!
    private var mockService: MockAIService!
    private var tempVocabularyFileURL: URL!
    private var vocabularyViewModel: VocabularyViewModel!

    private var originalEnableStreaming: Any?
    private var originalDirectPrimaryLanguage: Any?
    private var originalDirectSecondaryLanguage: Any?
    private var originalOCRTranslationTargetLanguage: Any?

    private enum StorageKeys {
        static let enableStreaming = "enableStreaming"
        static let directPrimaryLanguage = "directPrimaryLanguage"
        static let directSecondaryLanguage = "directSecondaryLanguage"
        static let ocrTranslationTargetLanguage = TranslationPreferences.Keys.ocrTranslationTargetLanguage
        static let ocrRecognitionPreset = TranslationPreferences.Keys.ocrRecognitionPreset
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

        let vocabularyTempDirectory = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        tempVocabularyFileURL = vocabularyTempDirectory.appendingPathComponent(
            "direct_translation_vocabulary_test_\(UUID().uuidString).json"
        )
        let vocabularyService = try VocabularyService(customURL: tempVocabularyFileURL)
        vocabularyViewModel = VocabularyViewModel(vocabularyService: vocabularyService)

        viewModel = DirectTranslationViewModel(
            historyService: historyService,
            aiServiceFactory: { [mockService] in mockService },
            vocabularyViewModel: vocabularyViewModel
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

        if let tempVocabularyFileURL, FileManager.default.fileExists(atPath: tempVocabularyFileURL.path) {
            try? FileManager.default.removeItem(at: tempVocabularyFileURL)
        }

        historyService = nil
        tempFileURL = nil
        viewModel = nil
        mockService = nil
        tempVocabularyFileURL = nil
        vocabularyViewModel = nil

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

    func testTranslateSingleUppercaseEnglishWordResolvesEnglishToKoreanEvenWhenPrimaryIsEnglish() async {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        UserDefaults.standard.set("en", forKey: StorageKeys.directPrimaryLanguage)
        UserDefaults.standard.set("ko", forKey: StorageKeys.directSecondaryLanguage)
        await mockService.setTranslateResult("사과")

        viewModel.translate(text: "APPLE")
        await waitForTranslationToComplete(viewModel)

        let source = await mockService.lastTranslateSourceLanguage
        let target = await mockService.lastTranslateTargetLanguage
        XCTAssertEqual(source, "en")
        XCTAssertEqual(target, "ko")
        XCTAssertEqual(viewModel.lastResolvedSourceLanguage, "en")
        XCTAssertEqual(viewModel.lastResolvedTargetLanguage, "ko")
    }

    // MARK: - Word Meaning Lookup & Save (HUD)

    func testSelectWordLooksUpMeaning() async throws {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        await mockService.setTranslateResult("번역 결과")
        await mockService.setChatResult(
            """
            {
              "meaning": "인사말",
              "usage": "만날 때 쓰는 말",
              "forms": null,
              "baseForm": null
            }
            """
        )

        viewModel.translate(text: "hello world")
        await waitForTranslationToComplete(viewModel)

        viewModel.selectWord("hello")
        try await waitUntil(timeout: 2.0) { self.viewModel.selectedWordMeaning != nil }

        XCTAssertEqual(viewModel.selectedWordForSave, "hello")
        XCTAssertEqual(viewModel.selectedWordMeaning?.meaning, "인사말")
        XCTAssertFalse(viewModel.isLookingUpWord)

        let messages = await mockService.lastChatMessages
        let message = try XCTUnwrap(messages?.first)
        XCTAssertTrue(message.content.contains("hello world"))
        XCTAssertTrue(message.content.contains("hello"))
    }

    func testSelectSameWordTogglesSelectionOff() async throws {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        await mockService.setTranslateResult("번역 결과")
        await mockService.setChatResult(#"{"meaning":"뜻","usage":"","forms":null,"baseForm":null}"#)

        viewModel.translate(text: "hello")
        await waitForTranslationToComplete(viewModel)

        viewModel.selectWord("hello")
        try await waitUntil(timeout: 2.0) { self.viewModel.selectedWordMeaning != nil }

        viewModel.selectWord("hello")

        XCTAssertNil(viewModel.selectedWordForSave)
        XCTAssertNil(viewModel.selectedWordMeaning)
        XCTAssertFalse(viewModel.isLookingUpWord)
    }

    func testSelectWordShowsFallbackMessageOnServiceError() async throws {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        await mockService.setTranslateResult("번역 결과")

        viewModel.translate(text: "hello")
        await waitForTranslationToComplete(viewModel)

        await mockService.setError(.rateLimitExceeded)
        viewModel.selectWord("hello")
        try await waitUntil(timeout: 2.0) { self.viewModel.selectedWordMeaning != nil }

        XCTAssertEqual(viewModel.selectedWordMeaning?.meaning, "의미를 찾지 못했습니다")
        XCTAssertFalse(viewModel.isLookingUpWord)
    }

    func testSaveSelectedWordAddsToSharedVocabulary() async throws {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        await mockService.setTranslateResult("안녕 세상")
        await mockService.setChatResult(#"{"meaning":"세계","usage":"","forms":null,"baseForm":null}"#)

        viewModel.translate(text: "hello world")
        await waitForTranslationToComplete(viewModel)

        viewModel.selectWord("world")
        try await waitUntil(timeout: 2.0) { self.viewModel.selectedWordMeaning != nil }

        viewModel.saveSelectedWord()
        try await waitUntil(timeout: 2.0) {
            !self.viewModel.vocabularyViewModel.words.isEmpty && self.viewModel.addedWordFeedback != nil
        }

        XCTAssertEqual(viewModel.addedWordFeedback, "'world' 저장됨")
        XCTAssertNil(viewModel.selectedWordForSave)
        XCTAssertNil(viewModel.selectedWordMeaning)
        XCTAssertFalse(viewModel.isAddingWord)

        let savedWords = viewModel.vocabularyViewModel.words
        XCTAssertEqual(savedWords.count, 1)
        XCTAssertEqual(savedWords.first?.word, "world")
        XCTAssertEqual(savedWords.first?.meaning, "세계")
        XCTAssertEqual(savedWords.first?.originalSentence, "hello world")
        XCTAssertEqual(savedWords.first?.translatedSentence, "안녕 세상")
    }

    func testSaveSelectedWordReportsAlreadySaved() async throws {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        await mockService.setTranslateResult("번역 결과")

        try await vocabularyViewModel.addWordReturningResult(
            VocabularyWord(
                word: "hello",
                originalSentence: "hello",
                translatedSentence: "번역",
                sourceLanguage: "en",
                targetLanguage: "ko"
            )
        )

        viewModel.translate(text: "hello")
        await waitForTranslationToComplete(viewModel)

        await mockService.setChatResult(#"{"meaning":"뜻","usage":"","forms":null,"baseForm":null}"#)
        viewModel.selectWord("hello")
        try await waitUntil(timeout: 2.0) { self.viewModel.selectedWordMeaning != nil }

        viewModel.saveSelectedWord()
        try await waitUntil(timeout: 2.0) { self.viewModel.addedWordFeedback != nil }

        XCTAssertEqual(viewModel.addedWordFeedback, "'hello' 이미 저장됨")
    }

    func testTranslateResetsWordWorkState() async throws {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        await mockService.setTranslateResult("첫 번역")
        await mockService.setChatResult(#"{"meaning":"뜻","usage":"","forms":null,"baseForm":null}"#)

        viewModel.translate(text: "first text")
        await waitForTranslationToComplete(viewModel)

        viewModel.selectWord("first")
        try await waitUntil(timeout: 2.0) { self.viewModel.selectedWordMeaning != nil }
        XCTAssertEqual(viewModel.selectedWordForSave, "first")

        viewModel.translate(text: "second text")
        await waitForTranslationToComplete(viewModel)

        XCTAssertNil(viewModel.selectedWordForSave)
        XCTAssertNil(viewModel.selectedWordMeaning)
        XCTAssertFalse(viewModel.isLookingUpWord)
        XCTAssertNil(viewModel.addedWordFeedback)
    }

    func testOriginalTextIsCollapsedByDefaultAndTogglesAfterCompletion() async {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        await mockService.setTranslateResult("번역 결과")

        let hudView = DirectTranslationView(viewModel: viewModel)

        viewModel.sourceText = "hello world"
        viewModel.streamingText = "번역 중"
        XCTAssertFalse(viewModel.isOriginalTextExpanded)
        XCTAssertFalse(hudView.canShowOriginalText)
        XCTAssertFalse(hudView.showsOriginalTextSection)

        viewModel.translate(text: "hello world")
        await waitForTranslationToComplete(viewModel)

        XCTAssertFalse(viewModel.isOriginalTextExpanded)
        XCTAssertTrue(hudView.canShowOriginalText)
        XCTAssertFalse(hudView.showsOriginalTextSection)

        viewModel.toggleOriginalText()
        XCTAssertTrue(viewModel.isOriginalTextExpanded)
        XCTAssertTrue(hudView.showsOriginalTextSection)

        viewModel.toggleOriginalText()
        XCTAssertFalse(viewModel.isOriginalTextExpanded)
        XCTAssertFalse(hudView.showsOriginalTextSection)
    }

    func testCollapsingOriginalTextClearsWordLookupState() async throws {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        await mockService.setTranslateResult("번역 결과")
        await mockService.setChatResult(#"{"meaning":"인사","usage":"","forms":null,"baseForm":null}"#)

        viewModel.translate(text: "hello world")
        await waitForTranslationToComplete(viewModel)

        viewModel.setOriginalTextExpanded(true)
        viewModel.selectWord("hello")
        try await waitUntil(timeout: 2.0) { self.viewModel.selectedWordMeaning != nil }
        XCTAssertEqual(viewModel.selectedWordForSave, "hello")

        viewModel.setOriginalTextExpanded(false)

        XCTAssertFalse(viewModel.isOriginalTextExpanded)
        XCTAssertNil(viewModel.selectedWordForSave)
        XCTAssertNil(viewModel.selectedWordMeaning)
        XCTAssertFalse(viewModel.isLookingUpWord)
        XCTAssertNil(viewModel.addedWordFeedback)
    }

    func testTranslateResetsOriginalTextExpandedState() async {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)
        await mockService.setTranslateResult("첫 번역")

        viewModel.translate(text: "first text")
        await waitForTranslationToComplete(viewModel)

        viewModel.setOriginalTextExpanded(true)
        XCTAssertTrue(viewModel.isOriginalTextExpanded)

        await mockService.setTranslateResult("둘째 번역")
        viewModel.translate(text: "second text")
        XCTAssertFalse(viewModel.isOriginalTextExpanded)

        await waitForTranslationToComplete(viewModel)
        XCTAssertFalse(viewModel.isOriginalTextExpanded)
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

    // MARK: - OCR Recognition Preset

    func testUpdateOCRRecognitionPresetPersistsReOCRsAndRetranslates() async {
        let suiteName = "DirectTranslationVM.OCRRecognition.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(false, forKey: StorageKeys.enableStreaming)
        defaults.set("ko", forKey: StorageKeys.ocrTranslationTargetLanguage)
        defaults.set(OCRRecognitionPreset.koreanEnglish.rawValue, forKey: StorageKeys.ocrRecognitionPreset)

        let ocrViewModel = DirectTranslationViewModel(
            historyService: historyService,
            userDefaults: defaults,
            purpose: .ocrTranslation,
            aiServiceFactory: { [mockService] in mockService }
        )
        Self.retainedViewModelsForStability.append(ocrViewModel)

        let rect = CGRect(x: 10, y: 20, width: 100, height: 50)
        let captureContext = OCRCaptureContext(
            rect: rect,
            displayID: CGDirectDisplayID(7),
            recognitionPreset: .koreanEnglish
        )
        ocrViewModel.attachOCRCaptureContext(captureContext)

        let probe = OCRRegionRecognizerProbe(result: .success("読み取り"))
        ocrViewModel.ocrRegionRecognizer = { context in
            await probe.recognize(context)
        }

        await mockService.setTranslateResult("첫번역")
        ocrViewModel.translate(text: "Hello", sourceLanguage: "en", targetLanguage: "ko")
        await waitForTranslationToComplete(ocrViewModel)

        await mockService.setTranslateResult("재OCR번역")
        ocrViewModel.updateOCRRecognitionPreset(.japanese)
        await waitUntil(timeout: 3.0) {
            !ocrViewModel.isLoading && !ocrViewModel.isStreaming && ocrViewModel.sourceText == "読み取り"
        }
        await waitForTranslationToComplete(ocrViewModel)

        let preferences = TranslationPreferences(defaults: defaults)
        XCTAssertEqual(preferences.ocrRecognitionPreset, .japanese)
        XCTAssertEqual(ocrViewModel.captureContext?.recognitionPreset, .japanese)
        XCTAssertEqual(ocrViewModel.captureContext?.rect, rect)
        XCTAssertEqual(ocrViewModel.captureContext?.displayID, 7)
        XCTAssertEqual(ocrViewModel.sourceText, "読み取り")
        XCTAssertEqual(ocrViewModel.translatedText, "재OCR번역")
        XCTAssertEqual(probe.callCount, 1)
        XCTAssertEqual(probe.lastContext?.recognitionPreset, .japanese)
        XCTAssertEqual(probe.lastContext?.rect, rect)
        XCTAssertEqual(probe.lastContext?.displayID, 7)

        let callCount = await mockService.translateCallCount
        let source = await mockService.lastTranslateSourceLanguage
        let target = await mockService.lastTranslateTargetLanguage
        let text = await mockService.lastTranslateText
        XCTAssertEqual(callCount, 2)
        XCTAssertEqual(source, "ja")
        XCTAssertEqual(target, "ko")
        XCTAssertEqual(text, "読み取り")
    }

    func testUpdateOCRRecognitionPresetNoOpsForGeneralPurpose() async {
        let suiteName = "DirectTranslationVM.OCRRecognition.general.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(false, forKey: StorageKeys.enableStreaming)
        defaults.set(OCRRecognitionPreset.koreanEnglish.rawValue, forKey: StorageKeys.ocrRecognitionPreset)

        let generalViewModel = DirectTranslationViewModel(
            historyService: historyService,
            userDefaults: defaults,
            purpose: .generalTranslation,
            aiServiceFactory: { [mockService] in mockService }
        )
        Self.retainedViewModelsForStability.append(generalViewModel)

        let probe = OCRRegionRecognizerProbe(result: .success("ignored"))
        generalViewModel.ocrRegionRecognizer = { context in
            await probe.recognize(context)
        }
        generalViewModel.attachOCRCaptureContext(
            OCRCaptureContext(
                rect: CGRect(x: 0, y: 0, width: 10, height: 10),
                displayID: 1,
                recognitionPreset: .koreanEnglish
            )
        )

        generalViewModel.updateOCRRecognitionPreset(.japanese)
        await waitForTranslationToComplete(generalViewModel)

        let preferences = TranslationPreferences(defaults: defaults)
        XCTAssertEqual(preferences.ocrRecognitionPreset, .koreanEnglish)
        XCTAssertEqual(probe.callCount, 0)
        XCTAssertEqual(generalViewModel.captureContext?.recognitionPreset, .koreanEnglish)
    }

    func testUpdateOCRTargetLanguageDoesNotInvokeReOCR() async {
        let suiteName = "DirectTranslationVM.OCRRecognition.target.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(false, forKey: StorageKeys.enableStreaming)
        defaults.set("ko", forKey: StorageKeys.ocrTranslationTargetLanguage)
        defaults.set(OCRRecognitionPreset.english.rawValue, forKey: StorageKeys.ocrRecognitionPreset)

        let ocrViewModel = DirectTranslationViewModel(
            historyService: historyService,
            userDefaults: defaults,
            purpose: .ocrTranslation,
            aiServiceFactory: { [mockService] in mockService }
        )
        Self.retainedViewModelsForStability.append(ocrViewModel)

        ocrViewModel.attachOCRCaptureContext(
            OCRCaptureContext(
                rect: CGRect(x: 1, y: 2, width: 30, height: 40),
                displayID: 3,
                recognitionPreset: .english
            )
        )

        let probe = OCRRegionRecognizerProbe(result: .success("should-not-run"))
        ocrViewModel.ocrRegionRecognizer = { context in
            await probe.recognize(context)
        }

        await mockService.setTranslateResult("첫번역")
        ocrViewModel.translate(text: "Hello", sourceLanguage: "en", targetLanguage: "ko")
        await waitForTranslationToComplete(ocrViewModel)

        await mockService.setTranslateResult("재번역")
        ocrViewModel.updateOCRTargetLanguage("ja")
        await waitForTranslationToComplete(ocrViewModel)

        XCTAssertEqual(probe.callCount, 0)
        XCTAssertEqual(ocrViewModel.translatedText, "재번역")

        let callCount = await mockService.translateCallCount
        XCTAssertEqual(callCount, 2)
    }

    func testUpdateOCRRecognitionPresetSkipsWhenSamePreset() async {
        let suiteName = "DirectTranslationVM.OCRRecognition.same.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(false, forKey: StorageKeys.enableStreaming)
        defaults.set(OCRRecognitionPreset.japanese.rawValue, forKey: StorageKeys.ocrRecognitionPreset)

        let ocrViewModel = DirectTranslationViewModel(
            historyService: historyService,
            userDefaults: defaults,
            purpose: .ocrTranslation,
            aiServiceFactory: { [mockService] in mockService }
        )
        Self.retainedViewModelsForStability.append(ocrViewModel)

        ocrViewModel.attachOCRCaptureContext(
            OCRCaptureContext(
                rect: CGRect(x: 0, y: 0, width: 5, height: 5),
                displayID: 1,
                recognitionPreset: .japanese
            )
        )

        let probe = OCRRegionRecognizerProbe(result: .success("skip"))
        ocrViewModel.ocrRegionRecognizer = { context in
            await probe.recognize(context)
        }

        await mockService.setTranslateResult("번역")
        ocrViewModel.translate(text: "こんにちは", sourceLanguage: "ja", targetLanguage: "ko")
        await waitForTranslationToComplete(ocrViewModel)

        ocrViewModel.updateOCRRecognitionPreset(.japanese)
        await waitForTranslationToComplete(ocrViewModel)

        XCTAssertEqual(probe.callCount, 0)
        let callCount = await mockService.translateCallCount
        XCTAssertEqual(callCount, 1)
    }

    func testUpdateOCRRecognitionPresetKeepsLoadingWhenCancellingInFlightTranslation() async {
        let suiteName = "DirectTranslationVM.OCRRecognition.loadingRace.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(false, forKey: StorageKeys.enableStreaming)
        defaults.set("ko", forKey: StorageKeys.ocrTranslationTargetLanguage)
        defaults.set(OCRRecognitionPreset.koreanEnglish.rawValue, forKey: StorageKeys.ocrRecognitionPreset)

        let ocrViewModel = DirectTranslationViewModel(
            historyService: historyService,
            userDefaults: defaults,
            purpose: .ocrTranslation,
            aiServiceFactory: { [mockService] in mockService }
        )
        Self.retainedViewModelsForStability.append(ocrViewModel)

        ocrViewModel.attachOCRCaptureContext(
            OCRCaptureContext(
                rect: CGRect(x: 0, y: 0, width: 20, height: 20),
                displayID: 1,
                recognitionPreset: .koreanEnglish
            )
        )

        let probe = OCRRegionRecognizerProbe(
            result: .success("再認識"),
            delayNanoseconds: 150_000_000
        )
        ocrViewModel.ocrRegionRecognizer = { context in
            await probe.recognize(context)
        }

        await mockService.setTranslateResult("느린번역")
        await mockService.setResponseDelay(nanoseconds: 500_000_000)

        ocrViewModel.translate(text: "Hello", sourceLanguage: "en", targetLanguage: "ko")
        await waitUntil(timeout: 1.0) { ocrViewModel.isLoading }
        XCTAssertNotNil(ocrViewModel.activeTaskID)

        await mockService.setTranslateResult("재OCR번역")
        await mockService.setResponseDelay(nanoseconds: 0)
        ocrViewModel.updateOCRRecognitionPreset(.japanese)

        // 취소된 번역 Task의 defer가 돌아도 재OCR 로딩이 유지되어야 한다.
        try? await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertTrue(ocrViewModel.isLoading)
        XCTAssertEqual(probe.callCount, 1)

        await waitUntil(timeout: 3.0) {
            !ocrViewModel.isLoading && ocrViewModel.sourceText == "再認識"
        }
        await waitForTranslationToComplete(ocrViewModel)

        XCTAssertEqual(ocrViewModel.translatedText, "재OCR번역")
        XCTAssertNil(ocrViewModel.errorMessage)
    }

    func testUpdateOCRRecognitionPresetDoesNotPersistWithoutRecognizer() {
        let suiteName = "DirectTranslationVM.OCRRecognition.noRecognizer.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(OCRRecognitionPreset.koreanEnglish.rawValue, forKey: StorageKeys.ocrRecognitionPreset)

        let ocrViewModel = DirectTranslationViewModel(
            historyService: historyService,
            userDefaults: defaults,
            purpose: .ocrTranslation,
            aiServiceFactory: { [mockService] in mockService }
        )
        Self.retainedViewModelsForStability.append(ocrViewModel)

        ocrViewModel.attachOCRCaptureContext(
            OCRCaptureContext(
                rect: CGRect(x: 0, y: 0, width: 10, height: 10),
                displayID: 1,
                recognitionPreset: .koreanEnglish
            )
        )

        ocrViewModel.updateOCRRecognitionPreset(.japanese)

        let preferences = TranslationPreferences(defaults: defaults)
        XCTAssertEqual(preferences.ocrRecognitionPreset, .koreanEnglish)
        XCTAssertEqual(ocrViewModel.captureContext?.recognitionPreset, .koreanEnglish)
        XCTAssertFalse(ocrViewModel.isLoading)
    }

    func testUpdateOCRTargetLanguageCancelsInFlightRecognition() async {
        let suiteName = "DirectTranslationVM.OCRRecognition.cancelOnTarget.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        defaults.set(false, forKey: StorageKeys.enableStreaming)
        defaults.set("ko", forKey: StorageKeys.ocrTranslationTargetLanguage)
        defaults.set(OCRRecognitionPreset.english.rawValue, forKey: StorageKeys.ocrRecognitionPreset)

        let ocrViewModel = DirectTranslationViewModel(
            historyService: historyService,
            userDefaults: defaults,
            purpose: .ocrTranslation,
            aiServiceFactory: { [mockService] in mockService }
        )
        Self.retainedViewModelsForStability.append(ocrViewModel)

        ocrViewModel.attachOCRCaptureContext(
            OCRCaptureContext(
                rect: CGRect(x: 0, y: 0, width: 10, height: 10),
                displayID: 2,
                recognitionPreset: .english
            )
        )

        let probe = OCRRegionRecognizerProbe(
            result: .success("OCR_OVERWRITE"),
            delayNanoseconds: 250_000_000
        )
        ocrViewModel.ocrRegionRecognizer = { context in
            await probe.recognize(context)
        }

        await mockService.setTranslateResult("첫번역")
        ocrViewModel.translate(text: "Hello", sourceLanguage: "en", targetLanguage: "ko")
        await waitForTranslationToComplete(ocrViewModel)

        ocrViewModel.updateOCRRecognitionPreset(.japanese)
        await waitUntil(timeout: 1.0) { probe.callCount == 1 }

        await mockService.setTranslateResult("타겟재번역")
        ocrViewModel.updateOCRTargetLanguage("ja")
        await waitForTranslationToComplete(ocrViewModel)

        // 늦게 끝나는 재OCR이 타겟 변경 결과를 덮어쓰지 않아야 한다.
        try? await Task.sleep(nanoseconds: 300_000_000)
        await waitForTranslationToComplete(ocrViewModel)

        XCTAssertEqual(ocrViewModel.sourceText, "Hello")
        XCTAssertEqual(ocrViewModel.translatedText, "타겟재번역")
        XCTAssertEqual(ocrViewModel.lastResolvedTargetLanguage, "ja")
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

// MARK: - OCR Region Recognizer Probe

@MainActor
private final class OCRRegionRecognizerProbe {
    var callCount = 0
    var lastContext: OCRCaptureContext?
    var result: Result<String, Error>
    var delayNanoseconds: UInt64

    init(result: Result<String, Error>, delayNanoseconds: UInt64 = 0) {
        self.result = result
        self.delayNanoseconds = delayNanoseconds
    }

    func recognize(_ context: OCRCaptureContext) async -> Result<String, Error> {
        callCount += 1
        lastContext = context
        if delayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: delayNanoseconds)
        }
        return result
    }
}

// MARK: - MockAIService Helpers

private extension MockAIService {
    func setTranslateResult(_ result: String) {
        translateResult = result
    }

    func setChatResult(_ result: String) {
        chatResult = result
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

    func setResponseDelay(nanoseconds: UInt64) {
        responseDelayNanoseconds = nanoseconds
    }
}
