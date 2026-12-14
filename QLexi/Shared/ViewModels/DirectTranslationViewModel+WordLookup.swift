//
//  DirectTranslationViewModel+WordLookup.swift
//  QLexi
//

import Foundation

/// HUD 원문 단어 뜻 조회 및 단어장 저장 로직
@MainActor
extension DirectTranslationViewModel {
    // MARK: - Properties

    /// 단어 뜻 조회/패널이 활성 상태인지. HUD 자동 숨김 연장 판단에 사용됩니다.
    var isWordPanelActive: Bool {
        selectedWordForSave != nil || isLookingUpWord || isAddingWord
    }

    // MARK: - Public Methods

    /// HUD 원문 섹션의 펼침 상태를 설정합니다. 접을 때는 진행 중인 단어 조회와 피드백 상태도 함께 정리합니다.
    func setOriginalTextExpanded(_ isExpanded: Bool) {
        guard isOriginalTextExpanded != isExpanded else { return }
        isOriginalTextExpanded = isExpanded
        if !isExpanded {
            resetWordWork()
        }
    }

    /// HUD 원문 섹션 펼침 상태를 전환합니다.
    func toggleOriginalText() {
        setOriginalTextExpanded(!isOriginalTextExpanded)
    }

    /// 원문에서 단어를 선택합니다. 같은 단어를 다시 누르면 선택이 해제됩니다.
    func selectWord(_ word: String) {
        guard !word.isEmpty else { return }

        if selectedWordForSave == word {
            cancelWordLookup()
            clearWordSelection()
            return
        }

        selectedWordForSave = word
        selectedWordMeaning = nil
        lookupSelectedWordMeaning(word)
    }

    /// 선택된 단어를 단어장에 저장하고 결과 피드백을 설정합니다.
    func saveSelectedWord() {
        guard !isAddingWord,
              let word = selectedWordForSave else { return }

        isAddingWord = true
        addedWordFeedback = nil

        let originalSentence = sourceText
        let translatedSentence = translatedText.isEmpty ? streamingText : translatedText
        let meaning = selectedWordMeaning
        let sourceLanguage = lastResolvedSourceLanguage
        let targetLanguage = lastResolvedTargetLanguage
        let vocabularyViewModel = self.vocabularyViewModel

        Task { [weak self] in
            let vocabularyWord = VocabularyWord(
                word: word,
                meaning: meaning?.meaning ?? "",
                usage: meaning?.usage ?? "",
                forms: meaning?.forms,
                baseForm: meaning?.baseForm,
                originalSentence: originalSentence,
                translatedSentence: translatedSentence,
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage
            )

            let result = await vocabularyViewModel.addWordReturningResult(vocabularyWord)

            guard let self, !Task.isCancelled else { return }

            self.clearWordSelection()

            switch result {
            case .saved:
                self.addedWordFeedback = "'\(word)' 저장됨"
            case .alreadySaved:
                self.addedWordFeedback = "'\(word)' 이미 저장됨"
            case .failed(let message):
                self.addedWordFeedback = message
            }

            self.isAddingWord = false
            self.clearFeedbackAfterDelay()
        }
    }

    /// 진행 중인 단어 조회/피드백 작업과 임시 상태를 모두 정리합니다.
    func resetWordWork() {
        cancelWordLookup()
        feedbackTask?.cancel()
        feedbackTask = nil
        clearWordSelection()
        isAddingWord = false
        addedWordFeedback = nil
    }

    // MARK: - Private Methods

    private func clearWordSelection() {
        selectedWordForSave = nil
        selectedWordMeaning = nil
        isLookingUpWord = false
    }

    private func lookupSelectedWordMeaning(_ word: String) {
        let sentence = sourceText
        guard !sentence.isEmpty else { return }

        lookupTask?.cancel()
        isLookingUpWord = true

        let targetLanguage = lastResolvedTargetLanguage

        lookupTask = Task { [weak self] in
            guard let self else { return }
            do {
                let info = try await self.lookupWordMeaning(
                    word: word,
                    sentence: sentence,
                    targetLanguage: targetLanguage
                )
                guard !Task.isCancelled else { return }
                self.completeWordLookup(info, for: word)
            } catch {
                guard !Task.isCancelled else { return }
                self.completeWordLookup(
                    WordMeaningInfo(
                        meaning: "의미를 찾지 못했습니다",
                        usage: "",
                        forms: nil,
                        baseForm: nil
                    ),
                    for: word
                )
            }
        }
    }

    private func completeWordLookup(_ info: WordMeaningInfo, for word: String) {
        guard selectedWordForSave == word else { return }
        selectedWordMeaning = info
        isLookingUpWord = false
    }

    private func cancelWordLookup() {
        lookupTask?.cancel()
        lookupTask = nil
    }

    /// AI로 단어의 구조화된 의미 정보를 조회합니다.
    private func lookupWordMeaning(
        word: String,
        sentence: String,
        targetLanguage: String
    ) async throws -> WordMeaningInfo {
        refreshAIService()

        guard let service = aiService else {
            throw AIServiceError.invalidAPIKey
        }

        return try await WordMeaningLookup.lookup(
            word: word,
            sentence: sentence,
            targetLanguage: targetLanguage,
            using: service
        )
    }

    private func clearFeedbackAfterDelay() {
        feedbackTask?.cancel()
        feedbackTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(AppMotion.successFeedbackDuration))
            guard !Task.isCancelled else { return }
            guard let self else { return }
            self.addedWordFeedback = nil
            self.feedbackTask = nil
        }
    }
}
