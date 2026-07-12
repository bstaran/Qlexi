//
//  OutputPaneView.swift
//  ELQ
//
//  Extracted from MainPopoverView.swift
//

import AppKit
import SwiftUI

struct OutputPaneView: View {
    @Environment(\.theme) private var theme
    @Environment(\.compactMode) private var compactMode
    let viewModel: ChatViewModel
    let vocabularyViewModel: VocabularyViewModel
    @Binding var selectedWordForSave: String?
    @Binding var selectedWordMeaning: WordMeaningInfo?
    @Binding var isLookingUpWord: Bool
    @Binding var addedWordFeedback: String?
    @Binding var isAddingWord: Bool
    @Binding var selectedTab: NavigationTab
    let sourceLanguage: String
    let targetLanguage: String

    @State private var ttsService = TTSService.shared
    @State private var lookupTask: Task<Void, Never>?
    @State private var feedbackTask: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Translation")
                .font(AppTypography.sectionTitle)
                .foregroundStyle(theme.textPrimary)

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    TranslationResultSectionView(
                        isStreaming: viewModel.isStreaming,
                        streamingText: viewModel.streamingText,
                        lastTranslationText: viewModel.lastTranslationText,
                        isLoading: viewModel.isLoading,
                        errorMessage: viewModel.errorMessage,
                        onCancel: { viewModel.cancelRequest() }
                    )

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
                .padding(.vertical, 4)
            }
            .scrollIndicators(.never)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            OutputStatusBarView(
                aiProviderDisplayName: aiProviderDisplayName,
                hasTranslation: viewModel.lastTranslationText != nil,
                isPlayingTranslation: isPlayingTranslation,
                onCopy: copyTranslation,
                onSpeakTranslation: speakTranslation
            )
        }
        .padding(compactMode ? 10 : 16)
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
        let providerString = UserDefaults.standard.string(forKey: "apiProvider") ?? AIProvider.claude.rawValue
        let provider = AIProvider(rawValue: providerString) ?? .claude
        return provider.displayName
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
        selectedTab = .vocabulary
    }

    private func handleWordSelection(_ word: String) {
        guard !word.isEmpty else { return }

        withAnimation(.easeInOut(duration: 0.2)) {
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
        }

        lookupWordMeaning(word)
    }

    private func lookupWordMeaning(_ word: String) {
        guard let originalText = viewModel.lastOriginalText else { return }

        lookupTask?.cancel()
        isLookingUpWord = true

        lookupTask = Task {
            do {
                let meaning = try await viewModel.lookupWordMeaning(word: word, sentence: originalText)
                guard !Task.isCancelled else { return }
                guard selectedWordForSave == word else { return }
                withAnimation(.easeInOut(duration: 0.15)) {
                    selectedWordMeaning = meaning
                }
            } catch {
                guard !Task.isCancelled else { return }
                guard selectedWordForSave == word else { return }
                withAnimation(.easeInOut(duration: 0.15)) {
                    selectedWordMeaning = WordMeaningInfo(
                        meaning: "Failed to look up meaning",
                        usage: "",
                        forms: nil,
                        baseForm: nil
                    )
                }
            }
            guard !Task.isCancelled else { return }
            if selectedWordForSave == word {
                isLookingUpWord = false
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

        let meaningText = composeMeaningText(selectedWordMeaning)

        Task {
            let vocabularyWord = VocabularyWord(
                word: word,
                meaning: meaningText,
                originalSentence: originalText,
                translatedSentence: translationText,
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage
            )

            await vocabularyViewModel.addWord(vocabularyWord)

            withAnimation(.easeInOut(duration: 0.2)) {
                selectedWordForSave = nil
                selectedWordMeaning = nil
                addedWordFeedback = "'\(word)' saved"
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

    private func composeMeaningText(_ info: WordMeaningInfo?) -> String {
        guard let info else { return "" }
        var parts = [info.meaning]
        if !info.usage.isEmpty {
            parts.append(info.usage)
        }
        if let forms = info.forms, !forms.isEmpty {
            parts.append(forms)
        }
        return parts.joined(separator: " / ")
    }

    private func clearFeedbackAfterDelay() {
        feedbackTask?.cancel()
        feedbackTask = Task {
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            withAnimation {
                addedWordFeedback = nil
            }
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
        selectedTab: .constant(.translate),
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
        selectedTab: .constant(.translate),
        sourceLanguage: "en",
        targetLanguage: "ko"
    )
    .frame(width: 360, height: 300)
    .withTheme()
    .preferredColorScheme(.light)
}
