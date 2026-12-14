//
//  OutputPaneView.swift
//  QLexi
//
//  Extracted from MainPopoverView.swift
//

import AppKit
import SwiftUI

struct OutputPaneView: View {
    @Environment(\.theme) private var theme
    @Environment(\.compactMode) private var compactMode
    @Environment(\.appLanguage) private var language
    let viewModel: ChatViewModel
    let vocabularyViewModel: VocabularyViewModel
    @Binding var selectedWordForSave: String?
    @Binding var selectedWordMeaning: WordMeaningInfo?
    @Binding var isLookingUpWord: Bool
    @Binding var addedWordFeedback: String?
    @Binding var isAddingWord: Bool
    var onOpenVocabulary: (String) -> Void
    let sourceLanguage: String
    let targetLanguage: String

    @State private var ttsService = TTSService.shared
    @State private var lookupTask: Task<Void, Never>?
    @State private var feedbackTask: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            SectionHeader(language.text(ko: "번역", en: "Translation"))

            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.xLarge) {
                    TranslationResultSectionView(
                        isStreaming: viewModel.isStreaming,
                        streamingText: viewModel.streamingText,
                        lastTranslationText: viewModel.lastTranslationText,
                        isLoading: viewModel.isLoading,
                        errorMessage: viewModel.errorMessage
                    ) {
                        viewModel.cancelRequest()
                    }

                    OriginalTextSectionView(
                        originalText: viewModel.lastOriginalText,
                        hasTranslation: viewModel.lastTranslationText != nil,
                        savedWords: vocabularyViewModel.savedWordTexts,
                        selectedWord: selectedWordForSave,
                        selectedWordMeaning: selectedWordMeaning,
                        isLookingUpWord: isLookingUpWord,
                        isAddingWord: isAddingWord,
                        addedWordFeedback: addedWordFeedback,
                        isPlayingOriginal: isPlayingOriginal,
                        sourceLanguage: sourceLanguage,
                        onSpeakOriginal: speakOriginal,
                        onWordTap: handleWordSelection,
                        onSaveWord: handleWordSave,
                        onOpenVocabulary: openVocabulary
                    )
                }
                .frame(maxWidth: AppLayout.readingMaxWidth, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, WordTokenizedView.tokenHorizontalPadding)
            }
            .padding(.horizontal, -WordTokenizedView.tokenHorizontalPadding)
            .scrollIndicators(.never)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            OutputStatusBarView(
                aiProviderDisplayName: aiProviderDisplayName,
                hasTranslation: viewModel.lastTranslationText != nil,
                isPlayingTranslation: isPlayingTranslation,
                onCopy: copyTranslation,
                onSpeakTranslation: speakTranslation
            )
        }
        .padding(compactMode ? AppSpacing.large : AppSpacing.xLarge)
        .background(theme.outputBackground)
        .onDisappear(perform: cancelTransientWork)
    }

    // MARK: - Computed Properties

    private var isPlayingOriginal: Bool {
        ttsService.isSpeaking && ttsService.currentText == viewModel.lastOriginalText
    }

    private var isPlayingTranslation: Bool {
        ttsService.isSpeaking && ttsService.currentText == viewModel.lastTranslationText
    }

    private var aiProviderDisplayName: String {
        TranslationPreferences().apiProviderSelection.displayName()
    }

    // MARK: - Actions

    private func speakOriginal() {
        guard let originalText = viewModel.lastOriginalText else { return }

        if isPlayingOriginal {
            ttsService.stop()
        } else {
            ttsService.speak(text: originalText, languageCode: sourceLanguage)
        }
    }

    private func speakTranslation() {
        if isPlayingTranslation {
            ttsService.stop()
        } else if let text = viewModel.lastTranslationText {
            ttsService.speak(text: text, languageCode: targetLanguage)
        }
    }

    private func copyTranslation() {
        guard let text = viewModel.lastTranslationText else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    private func openVocabulary(_ word: String) {
        vocabularyViewModel.searchText = word
        onOpenVocabulary(word)
    }

    private func handleWordSelection(_ word: String) {
        guard !word.isEmpty else { return }

        if selectedWordForSave == word {
            lookupTask?.cancel()
            lookupTask = nil
            selectedWordForSave = nil
            selectedWordMeaning = nil
            isLookingUpWord = false
            return
        }

        selectedWordForSave = word
        selectedWordMeaning = nil
        lookupWordMeaning(word)
    }

    private func lookupWordMeaning(_ word: String) {
        guard let originalText = viewModel.lastOriginalText else { return }

        lookupTask?.cancel()
        isLookingUpWord = true

        let meaningTarget = viewModel.wordMeaningTargetLanguage

        lookupTask = Task {
            do {
                let meaning = try await viewModel.lookupWordMeaning(
                    word: word,
                    sentence: originalText,
                    targetLanguage: meaningTarget
                )
                guard !Task.isCancelled else { return }
                completeWordLookup(meaning, for: word)
            } catch {
                guard !Task.isCancelled else { return }
                completeWordLookup(
                    WordMeaningInfo(
                        meaning: language.text(ko: "의미를 찾지 못했습니다", en: "Could not find meaning"),
                        usage: "",
                        forms: nil,
                        baseForm: nil
                    ),
                    for: word
                )
            }
        }
    }

    private func handleWordSave(_ word: String) {
        guard !word.isEmpty,
              let originalText = viewModel.lastOriginalText,
              let translationText = viewModel.lastTranslationText else { return }

        guard !isAddingWord else { return }

        isAddingWord = true
        addedWordFeedback = nil

        Task {
            let vocabularyWord = VocabularyWord(
                word: word,
                meaning: selectedWordMeaning?.meaning ?? "",
                usage: selectedWordMeaning?.usage ?? "",
                forms: selectedWordMeaning?.forms,
                baseForm: selectedWordMeaning?.baseForm,
                originalSentence: originalText,
                translatedSentence: translationText,
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage
            )

            let result = await vocabularyViewModel.addWordReturningResult(vocabularyWord)

            selectedWordForSave = nil
            selectedWordMeaning = nil

            switch result {
            case .saved:
                addedWordFeedback = language.text(ko: "'\(word)' 저장됨", en: "Saved '\(word)'")
            case .alreadySaved:
                addedWordFeedback = language.text(ko: "'\(word)' 이미 저장됨", en: "'\(word)' is already saved")
            case .failed(let message):
                addedWordFeedback = message
            }

            isAddingWord = false
            clearFeedbackAfterDelay()
        }
    }

    // MARK: - Helpers

    private func cancelTransientWork() {
        lookupTask?.cancel()
        lookupTask = nil
        feedbackTask?.cancel()
        feedbackTask = nil
        isLookingUpWord = false
        addedWordFeedback = nil
    }

    private func completeWordLookup(_ meaning: WordMeaningInfo, for word: String) {
        guard selectedWordForSave == word else { return }
        selectedWordMeaning = meaning
        isLookingUpWord = false
    }

    private func clearFeedbackAfterDelay() {
        feedbackTask?.cancel()
        feedbackTask = Task {
            try? await Task.sleep(for: .seconds(AppMotion.successFeedbackDuration))
            guard !Task.isCancelled else { return }
            addedWordFeedback = nil
            feedbackTask = nil
        }
    }
}

// MARK: - Preview

#Preview("Dark") {
    OutputPaneView(
        viewModel: ChatViewModel(),
        vocabularyViewModel: VocabularyViewModel(),
        selectedWordForSave: .constant(nil),
        selectedWordMeaning: .constant(nil),
        isLookingUpWord: .constant(false),
        addedWordFeedback: .constant(nil),
        isAddingWord: .constant(false),
        onOpenVocabulary: { _ in },
        sourceLanguage: "en",
        targetLanguage: "ko"
    )
    .frame(width: 360, height: 300)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    OutputPaneView(
        viewModel: ChatViewModel(),
        vocabularyViewModel: VocabularyViewModel(),
        selectedWordForSave: .constant(nil),
        selectedWordMeaning: .constant(nil),
        isLookingUpWord: .constant(false),
        addedWordFeedback: .constant(nil),
        isAddingWord: .constant(false),
        onOpenVocabulary: { _ in },
        sourceLanguage: "en",
        targetLanguage: "ko"
    )
    .frame(width: 360, height: 300)
    .withTheme()
    .preferredColorScheme(.light)
}
