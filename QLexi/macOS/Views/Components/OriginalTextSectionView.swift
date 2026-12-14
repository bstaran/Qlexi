//
//  OriginalTextSectionView.swift
//  QLexi
//

import SwiftUI

struct OriginalTextSectionView: View {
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
            VStack(alignment: .leading, spacing: AppSpacing.medium) {
                Divider()

                VStack(alignment: .leading, spacing: AppSpacing.small) {
                    headerRow

                    WordTokenizedView(
                        text: originalText,
                        savedWords: savedWords,
                        selectedWord: selectedWord,
                        alignsLeadingTextEdge: true,
                        onWordTap: onWordTap
                    )
                }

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
        SectionHeader(language.text(ko: "원문", en: "Original text"), size: .caption) {
            IconButton(
                isPlayingOriginal ? "stop.fill" : "speaker.wave.2",
                help: isPlayingOriginal
                    ? language.text(ko: "읽기 중지", en: "Stop speaking")
                    : language.text(ko: "원문 읽기", en: "Speak original text"),
                isOn: isPlayingOriginal,
                action: onSpeakOriginal
            )
        }
    }

    // MARK: - Feedback Row

    private func feedbackRow(_ feedback: String) -> some View {
        InlineStatus.success(feedback)
    }
}
