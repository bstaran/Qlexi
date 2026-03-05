//
//  OutputPaneView.swift
//  ELQ
//
//  Extracted from MainPopoverView.swift
//

import AVFoundation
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
    @State private var isHoveringOutput = false
    @State private var lookupTask: Task<Void, Never>?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    originalTextSection

                    translationResultSection
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
            }
            .scrollIndicators(.never)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            statusBar
                .padding(.top, 8)
        }
        .padding(compactMode ? 10 : 16)
        .onHover { isHoveringOutput = $0 }
    }

    // MARK: - Original Text Section

    @ViewBuilder
    private var originalTextSection: some View {
        if let originalText = viewModel.lastOriginalText,
           viewModel.lastTranslationText != nil {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text("ORIGINAL")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(theme.textTertiary)
                        .tracking(1.5)

                    Button(action: {
                        if isPlayingOriginal {
                            ttsService.stop()
                        } else {
                            ttsService.speak(text: originalText, languageCode: sourceLanguage)
                        }
                    }) {
                        Image(systemName: isPlayingOriginal ? "stop.fill" : "speaker.wave.2")
                            .font(.system(size: 10))
                            .foregroundColor(theme.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .help(isPlayingOriginal ? "Stop" : "Speak Original")
                }

                WordTokenizedView(
                    text: originalText,
                    savedWords: vocabularyViewModel.savedWordTexts,
                    selectedWord: selectedWordForSave,
                    onWordTap: { word in
                        handleWordSelection(word)
                    }
                )

                if let word = selectedWordForSave {
                    WordMeaningPanelView(
                        word: word,
                        selectedWordMeaning: selectedWordMeaning,
                        isLookingUpWord: isLookingUpWord,
                        isAddingWord: isAddingWord,
                        isSavedWord: vocabularyViewModel.savedWordTexts.contains(word.lowercased()),
                        sourceLanguage: sourceLanguage,
                        onSave: { handleWordSave(word) },
                        onOpenVocab: {
                            vocabularyViewModel.searchText = word
                            selectedTab = .vocabulary
                        }
                    )
                }

                if let feedback = addedWordFeedback {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 10))
                            .foregroundColor(theme.statusSuccess)
                        Text(feedback)
                            .font(.system(size: 10))
                            .foregroundColor(theme.textSecondary)
                    }
                    .transition(.opacity)
                }

                Rectangle()
                    .fill(theme.dividerColor)
                    .frame(height: 1)
                    .padding(.vertical, 4)
            }
        }
    }

    // MARK: - Translation Result Section

    @ViewBuilder
    private var translationResultSection: some View {
        if viewModel.isStreaming {
            VStack(alignment: .leading, spacing: 8) {
                Text(viewModel.streamingText)
                    .font(.system(size: 15))
                    .foregroundColor(theme.primaryColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)

                HStack(spacing: 6) {
                    ProgressView()
                        .scaleEffect(0.5)
                        .tint(theme.primaryColor)

                    Button(action: { viewModel.cancelRequest() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "stop.circle")
                                .font(.system(size: 11))
                            Text("Stop")
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(theme.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        } else if let lastTranslationText = viewModel.lastTranslationText {
            Text(lastTranslationText)
                .font(.system(size: 15))
                .foregroundColor(theme.primaryColor)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
        } else if viewModel.isLoading {
            HStack {
                ProgressView()
                    .scaleEffect(0.7)
                    .tint(theme.primaryColor)
                Text("Translating...")
                    .font(.system(size: 13))
                    .foregroundColor(theme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else if let errorMessage = viewModel.errorMessage {
            Text(errorMessage)
                .font(.system(size: 13))
                .foregroundColor(theme.statusError)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text("Translation will appear here...")
                .font(.system(size: 15))
                .foregroundColor(theme.textPlaceholder)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Status Bar

    private var statusBar: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(theme.statusSuccess.opacity(0.5))
                .frame(width: 6, height: 6)
            Text("ACCURATE \u{2022} \(aiProviderDisplayName)")
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(theme.textTertiary)
                .tracking(-0.3)

            Spacer()

            if viewModel.lastTranslationText != nil {
                HStack(spacing: 8) {
                    Button(action: copyTranslation) {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 14))
                            .foregroundColor(theme.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .help("Copy")

                    Button(action: {
                        if isPlayingTranslation {
                            ttsService.stop()
                        } else if let text = viewModel.lastTranslationText {
                            ttsService.speak(text: text, languageCode: targetLanguage)
                        }
                    }) {
                        Image(systemName: isPlayingTranslation ? "stop.fill" : "speaker.wave.2")
                            .font(.system(size: 14))
                            .foregroundColor(theme.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .help(isPlayingTranslation ? "Stop" : "Speak")
                }
                .opacity(isHoveringOutput ? 1 : 0.5)
                .animation(.easeInOut(duration: 0.15), value: isHoveringOutput)
            }
        }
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
        return provider.displayName.uppercased()
    }

    // MARK: - Actions

    private func copyTranslation() {
        guard let text = viewModel.lastTranslationText else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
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
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation {
                addedWordFeedback = nil
            }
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
