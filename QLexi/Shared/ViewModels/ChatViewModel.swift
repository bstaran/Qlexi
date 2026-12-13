//
//  ChatViewModel.swift
//  QLexi
//

import Foundation
import SwiftUI

@MainActor
@Observable
final class ChatViewModel: TranslationTaskHost {
    // MARK: - Published Properties

    var messages: [Message] = []
    var inputText: String = ""
    var lastOriginalText: String?
    var lastTranslationText: String?
    var lastGrammarExplanation: String?
    var lastAlternativeSuggestions: String?
    var lastVocabularyExplanation: String?
    var hasRequestedFollowUp: Bool = false
    var isLoading: Bool = false
    var errorMessage: String?

    // MARK: - Streaming Properties

    var streamingText: String = ""
    var isStreaming: Bool = false

    /// 스트리밍 응답 활성화 여부 (UserDefaults 기반)
    var enableStreaming: Bool {
        get {
            #if DEBUG
            if _isTestMode {
                return _testEnableStreaming
            }
            #endif
            return preferences.enableStreaming
        }
        set {
            #if DEBUG
            if _isTestMode {
                _testEnableStreaming = newValue
                return
            }
            #endif
            preferences.enableStreaming = newValue
        }
    }

    // MARK: - Internal Properties

    internal var aiService: (any AIService)?
    internal var currentTask: Task<Void, Never>?
    internal var activeTaskID: UUID?

    // MARK: - Session Management Properties

    /// 현재 활성화된 번역 세션
    var currentSession: TranslationSession?

    /// 현재 세션이 이미 히스토리에 저장되었는지 여부
    internal var isCurrentSessionSaved: Bool = false

    /// 히스토리 서비스 (세션 저장 및 로드)
    internal let historyService: HistoryService
    private let preferences: TranslationPreferences
    private let languageDetector: ((String) -> String?)?

    internal var wordMeaningTargetLanguage: String {
        currentSession?.targetLanguage ?? preferences.targetLanguage
    }

    // MARK: - Constants

    internal enum FollowUpPromptPrefix {
        static let grammar = "다음 문장의 문법 구조를 설명해주세요:"
        static let alternatives = "다음 문장의 다른 표현 방법을 3-5개 알려주세요:"
        static let vocabulary = "다음 문장의 주요 단어들의 의미를 설명해주세요:"
    }

    // MARK: - Test Support

    #if DEBUG
    private var _isTestMode = false
    private var _testEnableStreaming = false
    #endif

    // MARK: - Initialization

    init(
        historyService: HistoryService = .shared,
        preferences: TranslationPreferences? = nil,
        languageDetector: ((String) -> String?)? = nil
    ) {
        self.historyService = historyService
        self.preferences = preferences ?? TranslationPreferences()
        self.languageDetector = languageDetector
        refreshAIService()
    }

    #if DEBUG
    /// 테스트 전용 초기화 메서드
    init(
        testService: any AIService,
        historyService: HistoryService = .shared,
        preferences: TranslationPreferences? = nil,
        languageDetector: ((String) -> String?)? = nil
    ) {
        self.historyService = historyService
        self.preferences = preferences ?? TranslationPreferences()
        self.languageDetector = languageDetector
        self.aiService = testService
        self._isTestMode = true
        self._testEnableStreaming = false
    }
    #endif

    // MARK: - Public Methods

    /// API 설정이 변경되었을 때 AI 서비스를 새로고침합니다.
    func refreshAIService() {
        #if DEBUG
        if _isTestMode { return }
        #endif
        aiService = AIServiceHelper.createAIService()
    }

    /// 텍스트를 번역합니다.
    /// - Parameter text: 번역할 텍스트 (nil이면 inputText 사용)
    func translate(text: String? = nil) {
        let textToTranslate = text ?? inputText
        guard !textToTranslate.isEmpty else { return }

        lastOriginalText = textToTranslate
        lastTranslationText = nil
        resetFollowUpState()

        let detected = detectLanguage(for: textToTranslate)
        let resolved = TranslationLanguageResolver.resolve(
            source: preferences.sourceLanguage,
            target: preferences.targetLanguage,
            primary: preferences.directPrimaryLanguage,
            secondary: preferences.directSecondaryLanguage,
            detected: detected
        )
        let sourceLanguage = resolved.source
        let targetLanguage = resolved.target

        // 새 세션 생성 또는 기존 세션의 언어 쌍을 이번 resolve 결과로 갱신
        if currentSession == nil {
            createNewSession(sourceLanguage: sourceLanguage, targetLanguage: targetLanguage)
        } else {
            currentSession?.sourceLanguage = sourceLanguage
            currentSession?.targetLanguage = targetLanguage
        }

        addUserMessage(textToTranslate)
        clearInput()

        #if DEBUG
        print("[DEBUG] enableStreaming = \(enableStreaming)")
        #endif
        if enableStreaming {
            #if DEBUG
            print("[DEBUG] translateStreaming 호출")
            #endif
            translateStreaming(
                text: textToTranslate,
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage
            )
        } else {
            performAsyncTask { [weak self] service in
                let result = try await service.translate(
                    text: textToTranslate,
                    from: sourceLanguage,
                    to: targetLanguage
                )
                try Task.checkCancellation()
                self?.lastTranslationText = result
                self?.addAssistantMessage(result)
                await self?.saveCurrentSession()
            }
        }
    }

    /// 텍스트에 대해 질문하거나 대화를 진행합니다.
    /// - Parameter text: 질문/대화 텍스트 (nil이면 inputText 사용)
    func chat(text: String? = nil) {
        let userInput = text ?? inputText
        guard !userInput.isEmpty else { return }

        addUserMessage(userInput)
        clearInput()

        if enableStreaming {
            chatStreaming(messages: messages)
        } else {
            performAsyncTask { [weak self] service in
                guard let self else { return }
                let result = try await service.chat(messages: self.messages)
                try Task.checkCancellation()
                self.addAssistantMessage(result)
                await self.saveCurrentSession()
            }
        }
    }

    /// 텍스트의 의미와 문법을 설명합니다.
    /// - Parameter text: 설명할 텍스트
    func explain(text: String) {
        guard !text.isEmpty else { return }

        addUserMessage(text)

        performAsyncTask { [weak self] service in
            let result = try await service.explain(text: text)
            try Task.checkCancellation()
            self?.addAssistantMessage(result)
            await self?.saveCurrentSession()
        }
    }

    /// 대화 히스토리를 초기화합니다.
    func clearHistory() {
        cancelCurrentTask()
        messages.removeAll()
        inputText = ""
        errorMessage = nil
        isLoading = false
        currentSession = nil
        isCurrentSessionSaved = false
        lastOriginalText = nil
        lastTranslationText = nil
        resetFollowUpState()
    }

    /// 현재 진행 중인 요청을 취소합니다.
    func cancelRequest() {
        cancelCurrentTask()
        isLoading = false
        isStreaming = false
    }

    /// 에러 메시지를 지웁니다.
    func clearError() {
        errorMessage = nil
    }

    // MARK: - Internal Helper Methods

    /// 사용자 메시지를 추가합니다.
    internal func addUserMessage(_ content: String) {
        let message = Message(role: .user, content: content)
        messages.append(message)
    }

    /// 어시스턴트 메시지를 추가합니다.
    internal func addAssistantMessage(_ content: String) {
        let message = Message(role: .assistant, content: content)
        messages.append(message)
    }

    /// 입력 텍스트를 초기화합니다.
    private func clearInput() {
        inputText = ""
    }

    private func detectLanguage(for text: String) -> String? {
        if let languageDetector {
            return languageDetector(text)
        }
        return LanguageDetector.detect(
            for: text,
            preferredLanguageCodes: [
                preferences.directPrimaryLanguage,
                preferences.directSecondaryLanguage
            ]
        )
    }
}
