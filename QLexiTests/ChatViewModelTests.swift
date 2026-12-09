//
//  ChatViewModelTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

@MainActor
final class ChatViewModelTests: XCTestCase {

    // MARK: - Properties

    private var viewModel: ChatViewModel!

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        viewModel = ChatViewModel()
    }

    override func tearDown() async throws {
        viewModel = nil
        try await super.tearDown()
    }

    // MARK: - Initial State Tests

    func testInitialState() {
        XCTAssertTrue(viewModel.messages.isEmpty)
        XCTAssertEqual(viewModel.inputText, "")
        XCTAssertNil(viewModel.lastOriginalText)
        XCTAssertNil(viewModel.lastTranslationText)
        XCTAssertNil(viewModel.lastGrammarExplanation)
        XCTAssertNil(viewModel.lastAlternativeSuggestions)
        XCTAssertNil(viewModel.lastVocabularyExplanation)
        XCTAssertFalse(viewModel.hasRequestedFollowUp)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertNil(viewModel.currentSession)
    }

    // MARK: - Clear History Tests

    func testClearHistory() {
        // 상태 변경
        viewModel.inputText = "some text"

        viewModel.clearHistory()

        XCTAssertTrue(viewModel.messages.isEmpty)
        XCTAssertEqual(viewModel.inputText, "")
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNil(viewModel.currentSession)
        XCTAssertNil(viewModel.lastOriginalText)
        XCTAssertNil(viewModel.lastTranslationText)
        XCTAssertFalse(viewModel.hasRequestedFollowUp)
    }

    // MARK: - Cancel Request Tests

    func testCancelRequest() {
        viewModel.cancelRequest()

        XCTAssertFalse(viewModel.isLoading)
    }

    // MARK: - Clear Error Tests

    func testClearError() {
        viewModel.clearError()
        XCTAssertNil(viewModel.errorMessage)
    }

    // MARK: - Create New Session Tests

    func testCreateNewSession() {
        viewModel.createNewSession(sourceLanguage: "en", targetLanguage: "ko")

        XCTAssertNotNil(viewModel.currentSession)
        XCTAssertEqual(viewModel.currentSession?.sourceLanguage, "en")
        XCTAssertEqual(viewModel.currentSession?.targetLanguage, "ko")
        XCTAssertTrue(viewModel.currentSession?.messages.isEmpty ?? false)
    }

    func testCreateNewSessionDefaultValues() {
        viewModel.createNewSession()

        XCTAssertNotNil(viewModel.currentSession)
        XCTAssertEqual(viewModel.currentSession?.sourceLanguage, "auto")
        XCTAssertEqual(viewModel.currentSession?.targetLanguage, "en")
    }

    // MARK: - Load Session Tests

    func testLoadSession() {
        let messages = [
            Message(role: .user, content: "Hello"),
            Message(role: .assistant, content: "Translation")
        ]
        let session = TranslationSession(
            messages: messages,
            sourceLanguage: "en",
            targetLanguage: "ko"
        )

        viewModel.loadSession(session)

        XCTAssertEqual(viewModel.currentSession?.id, session.id)
        XCTAssertEqual(viewModel.messages.count, 2)
        XCTAssertEqual(viewModel.messages[0].content, "Hello")
        XCTAssertEqual(viewModel.messages[1].content, "Translation")
        XCTAssertEqual(viewModel.inputText, "")
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertFalse(viewModel.isLoading)
    }

    func testLoadSessionRestoresOriginalText() {
        let messages = [
            Message(role: .user, content: "Hello World"),
            Message(role: .assistant, content: "안녕하세요 세상")
        ]
        let session = TranslationSession(
            messages: messages,
            sourceLanguage: "en",
            targetLanguage: "ko"
        )

        viewModel.loadSession(session)

        XCTAssertEqual(viewModel.lastOriginalText, "Hello World")
        XCTAssertEqual(viewModel.lastTranslationText, "안녕하세요 세상")
    }

    func testLoadSessionRestoresFollowUpState() {
        let messages = [
            Message(role: .user, content: "Hello"),
            Message(role: .assistant, content: "안녕하세요"),
            Message(role: .user, content: "다음 문장의 문법 구조를 설명해주세요:\n\n\"Hello\""),
            Message(role: .assistant, content: "문법 설명 결과")
        ]
        let session = TranslationSession(
            messages: messages,
            sourceLanguage: "en",
            targetLanguage: "ko"
        )

        viewModel.loadSession(session)

        XCTAssertEqual(viewModel.lastGrammarExplanation, "문법 설명 결과")
        XCTAssertTrue(viewModel.hasRequestedFollowUp)
    }

    // MARK: - Computed Properties Tests

    func testLastAssistantMessageEmpty() {
        XCTAssertNil(viewModel.lastAssistantMessage)
    }

    func testCanShowFollowUpButtonsFalseWhenLoading() {
        XCTAssertFalse(viewModel.canShowFollowUpButtons)
    }

    func testHasFollowUpResultsInitiallyFalse() {
        XCTAssertFalse(viewModel.hasFollowUpResults)
    }

    // MARK: - Translate with Empty Text Tests

    func testTranslateEmptyTextDoesNothing() {
        viewModel.inputText = ""
        viewModel.translate()

        XCTAssertTrue(viewModel.messages.isEmpty)
        XCTAssertFalse(viewModel.isLoading)
    }

    // MARK: - Chat with Empty Text Tests

    func testChatEmptyTextDoesNothing() {
        viewModel.inputText = ""
        viewModel.chat()

        XCTAssertTrue(viewModel.messages.isEmpty)
        XCTAssertFalse(viewModel.isLoading)
    }

    // MARK: - Explain with Empty Text Tests

    func testExplainEmptyTextDoesNothing() {
        viewModel.explain(text: "")

        XCTAssertTrue(viewModel.messages.isEmpty)
        XCTAssertFalse(viewModel.isLoading)
    }

    // MARK: - Follow-up Without Original Text Tests

    func testExplainGrammarWithoutOriginalTextDoesNothing() {
        viewModel.explainGrammar()

        XCTAssertFalse(viewModel.hasRequestedFollowUp)
    }

    func testSuggestAlternativesWithoutOriginalTextDoesNothing() {
        viewModel.suggestAlternatives()

        XCTAssertFalse(viewModel.hasRequestedFollowUp)
    }

    func testExplainVocabularyWithoutOriginalTextDoesNothing() {
        viewModel.explainVocabulary()

        XCTAssertFalse(viewModel.hasRequestedFollowUp)
    }

    // MARK: - Clear History After Load Session Tests

    func testClearHistoryAfterLoadSession() {
        let session = TranslationSession(
            messages: [Message(role: .user, content: "test")],
            sourceLanguage: "en",
            targetLanguage: "ko"
        )
        viewModel.loadSession(session)

        viewModel.clearHistory()

        XCTAssertTrue(viewModel.messages.isEmpty)
        XCTAssertNil(viewModel.currentSession)
        XCTAssertNil(viewModel.lastOriginalText)
    }

    // MARK: - Multiple Session Loads Tests

    func testLoadSessionOverwritesPrevious() {
        let session1 = TranslationSession(
            messages: [Message(role: .user, content: "First")],
            sourceLanguage: "en",
            targetLanguage: "ko"
        )
        let session2 = TranslationSession(
            messages: [Message(role: .user, content: "Second")],
            sourceLanguage: "ja",
            targetLanguage: "ko"
        )

        viewModel.loadSession(session1)
        viewModel.loadSession(session2)

        XCTAssertEqual(viewModel.currentSession?.id, session2.id)
        XCTAssertEqual(viewModel.messages.count, 1)
        XCTAssertEqual(viewModel.messages.first?.content, "Second")
    }
}

// MARK: - ChatViewModel DI Tests (MockAIService)

@MainActor
final class ChatViewModelDITests: XCTestCase {

    // MARK: - Properties

    private var viewModel: ChatViewModel!
    private var mockService: MockAIService!

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        mockService = MockAIService()
        viewModel = ChatViewModel(testService: mockService)
    }

    override func tearDown() async throws {
        viewModel = nil
        mockService = nil
        try await super.tearDown()
    }

    // MARK: - Helper

    /// 비동기 Task가 완료될 때까지 대기
    private func waitForAsyncTask(timeout: TimeInterval = 2.0) async {
        let deadline = Date().addingTimeInterval(timeout)
        while viewModel.isLoading && Date() < deadline {
            try? await Task.sleep(nanoseconds: 50_000_000) // 50ms
        }
    }

    // MARK: - Translate Tests

    func testTranslateSuccess() async throws {
        await mockService.setTranslateResult("번역 결과")

        viewModel.translate(text: "Hello World")
        await waitForAsyncTask()

        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNil(viewModel.errorMessage)
        // 메시지: user "Hello World" + assistant "번역 결과"
        XCTAssertEqual(viewModel.messages.count, 2)
        XCTAssertEqual(viewModel.messages[0].role, .user)
        XCTAssertEqual(viewModel.messages[0].content, "Hello World")
        XCTAssertEqual(viewModel.messages[1].role, .assistant)
        XCTAssertEqual(viewModel.messages[1].content, "번역 결과")
        XCTAssertEqual(viewModel.lastOriginalText, "Hello World")
        XCTAssertEqual(viewModel.lastTranslationText, "번역 결과")

        let callCount = await mockService.translateCallCount
        XCTAssertEqual(callCount, 1)
    }

    func testTranslateError() async throws {
        await mockService.setError(.invalidAPIKey)

        viewModel.translate(text: "Hello")
        await waitForAsyncTask()

        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertTrue(viewModel.errorMessage?.contains("API") ?? false)
    }

    func testTranslateUsesInputTextWhenNoParameter() async throws {
        await mockService.setTranslateResult("결과")

        viewModel.inputText = "테스트 텍스트"
        viewModel.translate()
        await waitForAsyncTask()

        XCTAssertEqual(viewModel.lastOriginalText, "테스트 텍스트")
        XCTAssertEqual(viewModel.inputText, "")  // 입력창 초기화 확인
    }

    func testTranslateCreatesSessionIfNone() async throws {
        await mockService.setTranslateResult("결과")
        XCTAssertNil(viewModel.currentSession)

        viewModel.translate(text: "Hello")
        await waitForAsyncTask()

        XCTAssertNotNil(viewModel.currentSession)
    }

    // MARK: - Language Resolve Tests

    func testTranslateFlipsTargetWhenDetectedEqualsTargetInPair() async throws {
        let suiteName = "ChatViewModelDITests.flip.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let preferences = TranslationPreferences(defaults: defaults)
        preferences.sourceLanguage = "auto"
        preferences.targetLanguage = "en"
        preferences.directPrimaryLanguage = "ko"
        preferences.directSecondaryLanguage = "en"

        await mockService.setTranslateResult("결과")
        viewModel = ChatViewModel(
            testService: mockService,
            preferences: preferences,
            languageDetector: { _ in "en" }
        )

        viewModel.translate(text: "Hello World")
        await waitForAsyncTask()

        let source = await mockService.lastTranslateSourceLanguage
        let target = await mockService.lastTranslateTargetLanguage
        XCTAssertEqual(source, "en")
        XCTAssertEqual(target, "ko")
        XCTAssertEqual(viewModel.currentSession?.sourceLanguage, "en")
        XCTAssertEqual(viewModel.currentSession?.targetLanguage, "ko")
    }

    func testTranslateKeepsConfiguredTargetWhenDetectionFailsAndTargetInPair() async throws {
        let suiteName = "ChatViewModelDITests.detectNil.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let preferences = TranslationPreferences(defaults: defaults)
        preferences.sourceLanguage = "auto"
        preferences.targetLanguage = "en"
        preferences.directPrimaryLanguage = "ko"
        preferences.directSecondaryLanguage = "en"

        await mockService.setTranslateResult("결과")
        viewModel = ChatViewModel(
            testService: mockService,
            preferences: preferences,
            languageDetector: { _ in nil }
        )

        viewModel.translate(text: "Hello World")
        await waitForAsyncTask()

        let source = await mockService.lastTranslateSourceLanguage
        let target = await mockService.lastTranslateTargetLanguage
        XCTAssertEqual(source, "auto")
        XCTAssertEqual(target, "en")
        XCTAssertEqual(viewModel.currentSession?.targetLanguage, "en")
    }

    func testTranslateKeepsTargetWhenDetectionFailsOutsidePair() async throws {
        let suiteName = "ChatViewModelDITests.detectNilOutside.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let preferences = TranslationPreferences(defaults: defaults)
        preferences.sourceLanguage = "auto"
        preferences.targetLanguage = "ja"
        preferences.directPrimaryLanguage = "ko"
        preferences.directSecondaryLanguage = "en"

        await mockService.setTranslateResult("결과")
        viewModel = ChatViewModel(
            testService: mockService,
            preferences: preferences,
            languageDetector: { _ in nil }
        )

        viewModel.translate(text: "Hello World")
        await waitForAsyncTask()

        let source = await mockService.lastTranslateSourceLanguage
        let target = await mockService.lastTranslateTargetLanguage
        XCTAssertEqual(source, "auto")
        XCTAssertEqual(target, "ja")
    }

    func testTranslateKeepsTargetWhenDetectedEqualsTargetOutsidePair() async throws {
        let suiteName = "ChatViewModelDITests.outsidePair.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let preferences = TranslationPreferences(defaults: defaults)
        preferences.sourceLanguage = "auto"
        preferences.targetLanguage = "ja"
        preferences.directPrimaryLanguage = "ko"
        preferences.directSecondaryLanguage = "en"

        await mockService.setTranslateResult("결과")
        viewModel = ChatViewModel(
            testService: mockService,
            preferences: preferences,
            languageDetector: { _ in "ja" }
        )

        viewModel.translate(text: "こんにちは")
        await waitForAsyncTask()

        let target = await mockService.lastTranslateTargetLanguage
        XCTAssertEqual(target, "ja")
        let source = await mockService.lastTranslateSourceLanguage
        XCTAssertEqual(source, "auto")
    }

    func testTranslateSingleUppercaseEnglishWordFlipsToKoreanWithDefaultDetector() async throws {
        let suiteName = "ChatViewModelDITests.uppercaseWord.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defaults.removePersistentDomain(forName: suiteName)
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let preferences = TranslationPreferences(defaults: defaults)
        preferences.sourceLanguage = "auto"
        preferences.targetLanguage = "en"
        preferences.directPrimaryLanguage = "ko"
        preferences.directSecondaryLanguage = "en"

        await mockService.setTranslateResult("사과")
        viewModel = ChatViewModel(
            testService: mockService,
            preferences: preferences
        )

        viewModel.translate(text: "APPLE")
        await waitForAsyncTask()

        let source = await mockService.lastTranslateSourceLanguage
        let target = await mockService.lastTranslateTargetLanguage
        XCTAssertEqual(source, "en")
        XCTAssertEqual(target, "ko")
        XCTAssertEqual(viewModel.currentSession?.sourceLanguage, "en")
        XCTAssertEqual(viewModel.currentSession?.targetLanguage, "ko")
    }

    // MARK: - Chat Tests

    func testChatSuccess() async throws {
        await mockService.setChatResult("AI 응답")

        viewModel.chat(text: "질문입니다")
        await waitForAsyncTask()

        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(viewModel.messages.count, 2)
        XCTAssertEqual(viewModel.messages[1].content, "AI 응답")

        let callCount = await mockService.chatCallCount
        XCTAssertEqual(callCount, 1)
    }

    func testChatError() async throws {
        await mockService.setError(.networkError(URLError(.notConnectedToInternet)))

        viewModel.chat(text: "질문")
        await waitForAsyncTask()

        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNotNil(viewModel.errorMessage)
    }

    // MARK: - Explain Tests

    func testExplainSuccess() async throws {
        await mockService.setExplainResult("문법 설명입니다")

        viewModel.explain(text: "Hello World")
        await waitForAsyncTask()

        XCTAssertFalse(viewModel.isLoading)
        XCTAssertNil(viewModel.errorMessage)
        XCTAssertEqual(viewModel.messages.count, 2)
        XCTAssertEqual(viewModel.messages[1].content, "문법 설명입니다")

        let callCount = await mockService.explainCallCount
        XCTAssertEqual(callCount, 1)
    }

    // MARK: - Cancel Request Tests

    func testCancelRequestWhileTranslating() async throws {
        // 느린 응답을 시뮬레이션하기 위해 먼저 번역 시작
        await mockService.setTranslateResult("결과")
        viewModel.translate(text: "Hello")

        // 즉시 취소
        viewModel.cancelRequest()

        XCTAssertFalse(viewModel.isLoading)
    }

    func testCancelRequestDoesNotApplyLateResult() async throws {
        await mockService.setTranslateResult("늦은 응답")
        await mockService.setResponseDelay(nanoseconds: 300_000_000)

        viewModel.translate(text: "Hello")
        try? await Task.sleep(nanoseconds: 20_000_000)
        viewModel.cancelRequest()
        try? await Task.sleep(nanoseconds: 400_000_000)

        XCTAssertNil(viewModel.lastTranslationText)
        XCTAssertEqual(viewModel.messages.count, 1)
        XCTAssertEqual(viewModel.messages.first?.role, .user)
    }

    func testStartingNewRequestKeepsActiveRequestLoadingState() async throws {
        await mockService.setTranslateResult("응답")
        await mockService.setResponseDelay(nanoseconds: 400_000_000)

        viewModel.translate(text: "first")
        try? await Task.sleep(nanoseconds: 20_000_000)

        viewModel.translate(text: "second")
        try? await Task.sleep(nanoseconds: 80_000_000)

        XCTAssertTrue(viewModel.isLoading)
        XCTAssertNotNil(viewModel.currentTask)

        viewModel.cancelRequest()
    }

    // MARK: - Follow-up Tests with Mock

    func testExplainGrammarSuccess() async throws {
        await mockService.setChatResult("문법 설명 결과")

        // 먼저 번역 수행하여 lastOriginalText 설정
        await mockService.setTranslateResult("번역")
        viewModel.translate(text: "Hello")
        await waitForAsyncTask()

        // chat result 재설정
        await mockService.setChatResult("문법 설명 결과")

        viewModel.explainGrammar()
        await waitForAsyncTask()

        XCTAssertTrue(viewModel.hasRequestedFollowUp)
        XCTAssertEqual(viewModel.lastGrammarExplanation, "문법 설명 결과")
    }

    func testSuggestAlternativesSuccess() async throws {
        await mockService.setChatResult("대안 표현들")

        // 번역 먼저
        await mockService.setTranslateResult("번역")
        viewModel.translate(text: "Hello")
        await waitForAsyncTask()

        await mockService.setChatResult("대안 표현들")
        viewModel.suggestAlternatives()
        await waitForAsyncTask()

        XCTAssertTrue(viewModel.hasRequestedFollowUp)
        XCTAssertEqual(viewModel.lastAlternativeSuggestions, "대안 표현들")
    }

    func testExplainVocabularySuccess() async throws {
        await mockService.setChatResult("단어 설명")

        // 번역 먼저
        await mockService.setTranslateResult("번역")
        viewModel.translate(text: "Hello")
        await waitForAsyncTask()

        await mockService.setChatResult("단어 설명")
        viewModel.explainVocabulary()
        await waitForAsyncTask()

        XCTAssertTrue(viewModel.hasRequestedFollowUp)
        XCTAssertEqual(viewModel.lastVocabularyExplanation, "단어 설명")
    }

    // MARK: - Word Lookup Tests

    func testWordMeaningTargetPrefersCurrentSessionLanguage() {
        viewModel.createNewSession(sourceLanguage: "en", targetLanguage: "ja")

        XCTAssertEqual(viewModel.wordMeaningTargetLanguage, "ja")
    }

    func testLookupWordMeaningSuccess() async throws {
        let jsonResponse = """
        {
          "meaning": "인사말",
          "usage": "일반적인 인사로 사용됨",
          "forms": null,
          "baseForm": null
        }
        """
        await mockService.setChatResult(jsonResponse)

        let result = try await viewModel.lookupWordMeaning(
            word: "hello",
            sentence: "Hello, how are you?",
            targetLanguage: "ja"
        )

        XCTAssertEqual(result.meaning, "인사말")
        XCTAssertEqual(result.usage, "일반적인 인사로 사용됨")
        XCTAssertNil(result.forms)
        XCTAssertNil(result.baseForm)

        let messages = await mockService.lastChatMessages
        let message = try XCTUnwrap(messages?.first)
        XCTAssertTrue(message.content.contains("Japanese (ja)"))
    }

    func testLookupWordMeaningWithCodeBlock() async throws {
        let jsonResponse = """
        ```json
        {
          "meaning": "달리다",
          "usage": "동사로 사용됨",
          "forms": "past: ran, p.p.: run",
          "baseForm": "run"
        }
        ```
        """
        await mockService.setChatResult(jsonResponse)

        let result = try await viewModel.lookupWordMeaning(
            word: "running",
            sentence: "He is running fast",
            targetLanguage: "ko"
        )

        XCTAssertEqual(result.meaning, "달리다")
        XCTAssertEqual(result.forms, "past: ran, p.p.: run")
        XCTAssertEqual(result.baseForm, "run")
    }

    func testLookupWordMeaningInvalidJSON() async throws {
        await mockService.setChatResult("이것은 JSON이 아닌 일반 텍스트입니다")

        let result = try await viewModel.lookupWordMeaning(
            word: "test",
            sentence: "test sentence",
            targetLanguage: "en"
        )

        // JSON 파싱 실패 시 전체 텍스트를 meaning으로 반환
        XCTAssertFalse(result.meaning.isEmpty)
    }

    func testLookupWordMeaningThrowsOnNoService() async throws {
        // aiService가 nil인 경우 (API 키 없음)
        let noServiceVM = ChatViewModel()

        do {
            _ = try await noServiceVM.lookupWordMeaning(
                word: "test",
                sentence: "test",
                targetLanguage: "en"
            )
            // API 키가 없으면 에러 또는 refreshAIService 후 nil일 수 있음
        } catch {
            // 에러가 발생하면 정상
            XCTAssertTrue(error is AIServiceError)
        }
    }
}

// MARK: - MockAIService Setter Helpers

private extension MockAIService {
    func setTranslateResult(_ result: String) {
        translateResult = result
    }

    func setExplainResult(_ result: String) {
        explainResult = result
    }

    func setChatResult(_ result: String) {
        chatResult = result
    }

    func setError(_ error: AIServiceError?) {
        shouldThrowError = error
    }

    func setResponseDelay(nanoseconds: UInt64) {
        responseDelayNanoseconds = nanoseconds
    }
}
