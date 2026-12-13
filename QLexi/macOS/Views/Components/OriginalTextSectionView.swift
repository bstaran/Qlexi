//
//  OriginalTextSectionView.swift
//  QLexi
//

import SwiftUI

struct OriginalTextSectionView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    let originalText: String?
    let hasTranslation: Bool
    let savedWords: Set<String>
    let selectedWord: String?
    let selectedWordMeaning: WordMeaningInfo?
    let isLookingUpWord: Bool
    let isAddingWord: Bool
    let addedWordFeedback: String?
    let isPlayingOriginal: Bool
    let sourceLanguage: String
    var onSpeakOriginal: () -> Void
    var onWordTap: (String) -> Void
    var onSaveWord: (String) -> Void
    var onOpenVocabulary: (String) -> Void

    var body: some View {
        if let originalText, hasTranslation {
            VStack(alignment: .leading, spacing: 8) {
                Divider()

                headerRow

                WordTokenizedView(
                    text: originalText,
                    savedWords: savedWords,
                    selectedWord: selectedWord,
                    onWordTap: onWordTap
                )

                if let word = selectedWord {
                    WordMeaningPanelView(
                        word: word,
                        selectedWordMeaning: selectedWordMeaning,
                        isLookingUpWord: isLookingUpWord,
                        isAddingWord: isAddingWord,
                        isSavedWord: savedWords.contains(word.lowercased()),
                        sourceLanguage: sourceLanguage,
                        onSave: { onSaveWord(word) },
                        onOpenVocab: { onOpenVocabulary(word) }
                    )
                }

                if let feedback = addedWordFeedback {
                    feedbackRow(feedback)
                }
            }
        }
    }

    // MARK: - Header Row

    private var headerRow: some View {
        HStack(spacing: 6) {
            Text(language.text(ko: "원문", en: "Original text"))
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)

            Button(action: onSpeakOriginal) {
                Image(systemName: isPlayingOriginal ? "stop.fill" : "speaker.wave.2")
                    .font(typography.control)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(isPlayingOriginal ? theme.brandPrimary : theme.textSecondary)
            .help(
                isPlayingOriginal
                    ? language.text(ko: "읽기 중지", en: "Stop speaking")
                    : language.text(ko: "원문 읽기", en: "Speak original text")
            )
            .accessibilityLabel(
                isPlayingOriginal
                    ? language.text(ko: "읽기 중지", en: "Stop speaking")
                    : language.text(ko: "원문 읽기", en: "Speak original text")
            )
        }
    }

    // MARK: - Feedback Row

    private func feedbackRow(_ feedback: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark.circle.fill")
                .font(typography.metadata)
                .foregroundStyle(theme.statusSuccess)
            Text(feedback)
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)
        }
        .transition(AppMotion.opacityTransition)
    }
}
