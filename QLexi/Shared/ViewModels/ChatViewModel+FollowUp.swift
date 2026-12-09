//
//  ChatViewModel+FollowUp.swift
//  QLexi
//

import Foundation

// MARK: - Follow-up Questions

extension ChatViewModel {
    // MARK: - Follow-up Question Computed Properties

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
            try Task.checkCancellation()
            self.lastGrammarExplanation = result
            self.addAssistantMessage(result)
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
            try Task.checkCancellation()
            self.lastAlternativeSuggestions = result
            self.addAssistantMessage(result)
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
            try Task.checkCancellation()
            self.lastVocabularyExplanation = result
            self.addAssistantMessage(result)
            await self.saveCurrentSession()
        }
    }

    // MARK: - Follow-up State Management

    /// 후속 질문 상태를 초기화합니다.
    internal func resetFollowUpState() {
        hasRequestedFollowUp = false
        clearFollowUpResponses()
    }

    /// 후속 질문 응답들을 초기화합니다.
    private func clearFollowUpResponses() {
        lastGrammarExplanation = nil
        lastAlternativeSuggestions = nil
        lastVocabularyExplanation = nil
    }
}
