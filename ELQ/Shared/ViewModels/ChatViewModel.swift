//
//  ChatViewModel.swift
//  ELQ
//

import Foundation
import SwiftUI

@Observable
final class ChatViewModel {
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

    // MARK: - Private Properties

    private var aiService: (any AIService)?
    private var currentTask: Task<Void, Never>?

    // MARK: - Session Management Properties

    /// 현재 활성화된 번역 세션
    var currentSession: TranslationSession?

    /// 현재 세션이 이미 히스토리에 저장되었는지 여부
    private var isCurrentSessionSaved: Bool = false

    /// 히스토리 서비스 (세션 저장 및 로드)
    private let historyService = HistoryService.shared

    // MARK: - AppStorage Keys

    private enum StorageKeys {
        static let provider = "apiProvider"
        static let sourceLanguage = "sourceLanguage"
        static let targetLanguage = "targetLanguage"
    }

    // MARK: - Initialization

    init() {
        refreshAIService()
    }

    // MARK: - Public Methods

    /// API 설정이 변경되었을 때 AI 서비스를 새로고침합니다.
    func refreshAIService() {
        let providerString = UserDefaults.standard.string(forKey: StorageKeys.provider) ?? AIProvider.claude.rawValue
        let provider = AIProvider(rawValue: providerString) ?? .claude
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider)
        let rawApiKey = ProviderSettingsStore.apiKey(for: provider)
        let apiKey = rawApiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let rawModelName = ProviderSettingsStore.modelName(for: provider)
        let trimmedModelName = rawModelName?.trimmingCharacters(in: .whitespacesAndNewlines)
        let modelName = (trimmedModelName?.isEmpty == false) ? trimmedModelName : nil
        let rawCustomBaseURL = ProviderSettingsStore.customBaseURL(for: provider)
        let trimmedCustomBaseURL = rawCustomBaseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let customBaseURL = trimmedCustomBaseURL.isEmpty ? nil : validateCustomBaseURL(trimmedCustomBaseURL)

        if provider != .ollama && apiKey.isEmpty {
            aiService = nil
            return
        }

        let configuration = AIServiceConfiguration(
            apiKey: apiKey,
            provider: provider,
            model: modelName,
            customBaseURL: customBaseURL
        )
        aiService = AIServiceFactory.create(configuration: configuration)
    }

    /// 사용자가 입력한 Custom Base URL을 검증합니다.
    /// - Parameter urlString: 검증할 URL 문자열
    /// - Returns: 유효한 URL이면 URL 객체 반환, 그렇지 않으면 nil
    private func validateCustomBaseURL(_ urlString: String) -> URL? {
        guard let url = URL(string: urlString),
              let scheme = url.scheme,
              ["http", "https"].contains(scheme),
              url.host != nil else {
            return nil
        }
        return url
    }

    /// 텍스트를 번역합니다.
    /// - Parameter text: 번역할 텍스트 (nil이면 inputText 사용)
    func translate(text: String? = nil) {
        let textToTranslate = text ?? inputText
        guard !textToTranslate.isEmpty else { return }

        lastOriginalText = textToTranslate
        lastTranslationText = nil
        resetFollowUpState()

        let rawSourceLanguage = UserDefaults.standard.string(forKey: StorageKeys.sourceLanguage) ?? "auto"
        let trimmedSourceLanguage = rawSourceLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
        let sourceLanguage = trimmedSourceLanguage.isEmpty ? "auto" : trimmedSourceLanguage

        let rawTargetLanguage = UserDefaults.standard.string(forKey: StorageKeys.targetLanguage) ?? "en"
        let trimmedTargetLanguage = rawTargetLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
        let targetLanguage = trimmedTargetLanguage.isEmpty ? "en" : trimmedTargetLanguage

        // 새 세션 생성 또는 기존 세션에 메시지 추가
        if currentSession == nil {
            createNewSession(sourceLanguage: sourceLanguage, targetLanguage: targetLanguage)
        }

        addUserMessage(textToTranslate)
        clearInput()

        performAsyncTask { [weak self] service in
            let result = try await service.translate(
                text: textToTranslate,
                from: sourceLanguage,
                to: targetLanguage
            )
            self?.lastTranslationText = result
            await self?.addAssistantMessage(result)
            await self?.saveCurrentSession()
        }
    }

    /// 텍스트에 대해 질문하거나 대화를 진행합니다.
    /// - Parameter text: 질문/대화 텍스트 (nil이면 inputText 사용)
    func chat(text: String? = nil) {
        let userInput = text ?? inputText
        guard !userInput.isEmpty else { return }

        addUserMessage(userInput)
        clearInput()

        performAsyncTask { [weak self] service in
            guard let self else { return }
            let result = try await service.chat(messages: self.messages)
            await self.addAssistantMessage(result)
            await self.saveCurrentSession()
        }
    }

    /// 텍스트의 의미와 문법을 설명합니다.
    /// - Parameter text: 설명할 텍스트
    func explain(text: String) {
        guard !text.isEmpty else { return }

        addUserMessage(text)

        performAsyncTask { [weak self] service in
            let result = try await service.explain(text: text)
            await self?.addAssistantMessage(result)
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
    }

    /// 에러 메시지를 지웁니다.
    func clearError() {
        errorMessage = nil
    }

    // MARK: - Follow-up Question Properties

    /// 마지막 AI 응답 텍스트를 반환합니다.
    var lastAssistantMessage: String? {
        messages.last(where: { $0.role == .assistant })?.content
    }

    /// 후속 질문 버튼을 표시할지 여부
    var canShowFollowUpButtons: Bool {
        !isLoading && lastOriginalText != nil && lastTranslationText != nil && errorMessage == nil
    }

    /// 후속 질문 결과가 있는지 여부
    var hasFollowUpResults: Bool {
        lastGrammarExplanation != nil
            || lastAlternativeSuggestions != nil
            || lastVocabularyExplanation != nil
    }

    private enum FollowUpPromptPrefix {
        static let grammar = "다음 문장의 문법 구조를 설명해주세요:"
        static let alternatives = "다음 문장의 다른 표현 방법을 3-5개 알려주세요:"
        static let vocabulary = "다음 문장의 주요 단어들의 의미를 설명해주세요:"
    }

    // MARK: - Follow-up Question Methods

    /// 번역 결과의 문법을 설명합니다.
    func explainGrammar() {
        guard let originalText = lastOriginalText else { return }

        hasRequestedFollowUp = true
        let prompt = "\(FollowUpPromptPrefix.grammar)\n\n\"\(originalText)\""
        addUserMessage(prompt)

        performAsyncTask { [weak self] service in
            guard let self else { return }
            let result = try await service.chat(messages: self.messages)
            self.lastGrammarExplanation = result
            await self.addAssistantMessage(result)
            await self.saveCurrentSession()
        }
    }

    /// 같은 의미의 다른 표현들을 제시합니다.
    func suggestAlternatives() {
        guard let originalText = lastOriginalText else { return }

        hasRequestedFollowUp = true
        let prompt = "\(FollowUpPromptPrefix.alternatives)\n\n\"\(originalText)\""
        addUserMessage(prompt)

        performAsyncTask { [weak self] service in
            guard let self else { return }
            let result = try await service.chat(messages: self.messages)
            self.lastAlternativeSuggestions = result
            await self.addAssistantMessage(result)
            await self.saveCurrentSession()
        }
    }

    /// 주요 단어들의 의미를 설명합니다.
    func explainVocabulary() {
        guard let originalText = lastOriginalText else { return }

        hasRequestedFollowUp = true
        let prompt = "\(FollowUpPromptPrefix.vocabulary)\n\n\"\(originalText)\""
        addUserMessage(prompt)

        performAsyncTask { [weak self] service in
            guard let self else { return }
            let result = try await service.chat(messages: self.messages)
            self.lastVocabularyExplanation = result
            await self.addAssistantMessage(result)
            await self.saveCurrentSession()
        }
    }

    // MARK: - Session Management Methods

    /// 새로운 번역 세션을 생성합니다.
    /// - Parameters:
    ///   - sourceLanguage: 원본 언어 코드
    ///   - targetLanguage: 대상 언어 코드
    func createNewSession(sourceLanguage: String = "auto", targetLanguage: String = "en") {
        currentSession = TranslationSession(
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )
    }

    /// 현재 세션을 HistoryService에 저장합니다.
    @MainActor
    func saveCurrentSession() async {
        guard var session = currentSession else { return }

        // 현재 메시지들을 세션에 동기화
        session.messages = messages

        // 세션이 비어있지 않은 경우에만 저장
        guard !session.isEmpty else { return }

        // 히스토리 서비스에 저장 (actor 호출)
        do {
            if isCurrentSessionSaved {
                // 기존 세션 업데이트
                try await historyService.updateSession(session)
            } else {
                // 새 세션 추가
                try await historyService.addSession(session)
                isCurrentSessionSaved = true
            }
            currentSession = session
        } catch {
            print("⚠️ Failed to save session: \(error)")
        }
    }

    /// 기존 세션을 로드합니다.
    /// - Parameter session: 로드할 번역 세션
    func loadSession(_ session: TranslationSession) {
        // 현재 진행 중인 작업 취소
        cancelCurrentTask()

        // 세션 설정
        currentSession = session
        messages = session.messages
        inputText = ""
        errorMessage = nil
        isLoading = false
        isCurrentSessionSaved = true  // 기존 세션이므로 이미 저장됨
        restoreSessionState(from: session.messages)
    }

    // MARK: - Private Methods

    private func addUserMessage(_ content: String) {
        let message = Message(role: .user, content: content)
        messages.append(message)
    }

    @MainActor
    private func addAssistantMessage(_ content: String) {
        let message = Message(role: .assistant, content: content)
        messages.append(message)
    }

    private func clearInput() {
        inputText = ""
    }

    private func clearFollowUpResponses() {
        lastGrammarExplanation = nil
        lastAlternativeSuggestions = nil
        lastVocabularyExplanation = nil
    }

    private func resetFollowUpState() {
        hasRequestedFollowUp = false
        clearFollowUpResponses()
    }

    private func isFollowUpPrompt(_ content: String) -> Bool {
        content.hasPrefix(FollowUpPromptPrefix.grammar)
            || content.hasPrefix(FollowUpPromptPrefix.alternatives)
            || content.hasPrefix(FollowUpPromptPrefix.vocabulary)
    }

    private func restoreSessionState(from messages: [Message]) {
        let latestOriginalIndex = messages.lastIndex(where: { message in
            message.role == .user && !isFollowUpPrompt(message.content)
        })

        lastOriginalText = latestOriginalIndex.map { messages[$0].content }
        lastTranslationText = nil
        resetFollowUpState()

        guard let latestOriginalIndex else { return }

        if latestOriginalIndex + 1 < messages.count,
           let translationMessage = messages[(latestOriginalIndex + 1)...].first(where: { $0.role == .assistant }) {
            lastTranslationText = translationMessage.content
        }

        guard latestOriginalIndex < messages.count - 1 else { return }

        for index in latestOriginalIndex..<(messages.count - 1) {
            let message = messages[index]
            let nextMessage = messages[index + 1]
            guard message.role == .user, nextMessage.role == .assistant else { continue }

            if message.content.hasPrefix(FollowUpPromptPrefix.grammar) {
                lastGrammarExplanation = nextMessage.content
            } else if message.content.hasPrefix(FollowUpPromptPrefix.alternatives) {
                lastAlternativeSuggestions = nextMessage.content
            } else if message.content.hasPrefix(FollowUpPromptPrefix.vocabulary) {
                lastVocabularyExplanation = nextMessage.content
            }
        }

        let followUpPromptExists: Bool
        if latestOriginalIndex + 1 < messages.count {
            followUpPromptExists = messages[(latestOriginalIndex + 1)...].contains { message in
                message.role == .user && isFollowUpPrompt(message.content)
            }
        } else {
            followUpPromptExists = false
        }

        hasRequestedFollowUp = followUpPromptExists || hasFollowUpResults
    }

    private func cancelCurrentTask() {
        currentTask?.cancel()
        currentTask = nil
    }

    private func performAsyncTask(_ operation: @escaping (any AIService) async throws -> Void) {
        refreshAIService()
        cancelCurrentTask()

        guard let service = aiService else {
            errorMessage = "API 키가 설정되지 않았습니다. 설정에서 API 키를 입력해주세요."
            return
        }

        isLoading = true
        errorMessage = nil

        currentTask = Task { @MainActor [weak self] in
            defer {
                self?.isLoading = false
                self?.currentTask = nil
            }

            do {
                try await operation(service)
            } catch is CancellationError {
                self?.errorMessage = "요청이 취소되었습니다."
            } catch let error as AIServiceError {
                self?.errorMessage = error.localizedDescription
            } catch {
                self?.errorMessage = "알 수 없는 오류: \(error.localizedDescription)"
            }
        }
    }
}
