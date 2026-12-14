//
//  WordMeaningPanelView.swift
//  QLexi
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

struct WordMeaningPanelView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    let word: String
    let selectedWordMeaning: WordMeaningInfo?
    let isLookingUpWord: Bool
    let isAddingWord: Bool
    let isSavedWord: Bool
    let sourceLanguage: String
    var showsCardChrome = true
    var onSave: () -> Void
    var onOpenVocab: () -> Void

    @State private var ttsService = TTSService.shared

    var body: some View {
        Group {
            if showsCardChrome {
                SurfaceCard(.card) {
                    panelContents
                }
            } else {
                VStack(alignment: .leading, spacing: AppSpacing.medium) {
                    panelContents
                }
            }
        }
        .transition(
            AppMotion.subtleTransition(
                reduceMotion: accessibilityReduceMotion,
                offset: AppMotion.subtleOffset
            )
        )
    }

    @ViewBuilder
    private var panelContents: some View {
        headerRow

        if isLookingUpWord {
            loadingIndicator
                .transition(AppMotion.opacityTransition)
        } else if let info = selectedWordMeaning {
            let tags = formTags(for: info)
            if !tags.isEmpty {
                TagFlow(Array(tags.enumerated()), id: \.offset) { _, entry in
                    Tag(entry.label, value: entry.value)
                }
                .transition(AppMotion.opacityTransition)
            }

            meaningContent(info)
                .transition(AppMotion.opacityTransition)
        }
    }

    // MARK: - Header Row

    private var headerRow: some View {
        HStack(alignment: .center, spacing: AppSpacing.small) {
            HStack(alignment: .center, spacing: AppSpacing.xSmall) {
                Text(word)
                    .font(typography.workspaceTitle)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)

                let isPlayingWord = ttsService.isSpeaking && ttsService.currentText == word
                IconButton(
                    isPlayingWord ? "stop.fill" : "speaker.wave.2",
                    help: language.text(ko: "\(word) 발음 듣기", en: "Pronounce \(word)"),
                    isOn: isPlayingWord
                ) {
                    if isPlayingWord {
                        ttsService.stop()
                    } else {
                        ttsService.speakWord(word: word, languageCode: sourceLanguage)
                    }
                }
            }

            Spacer(minLength: AppSpacing.small)

            if !isLookingUpWord, selectedWordMeaning != nil {
                actionButton
            }
        }
    }

    // MARK: - Action Button

    @ViewBuilder
    private var actionButton: some View {
        if isSavedWord {
            HStack(spacing: AppSpacing.xSmall) {
                Badge(
                    language.text(ko: "저장됨", en: "Saved"),
                    tone: .brand,
                    systemImage: "bookmark.fill"
                )

                IconButton(
                    "character.book.closed",
                    help: language.text(ko: "단어장에서 보기", en: "View in Vocabulary"),
                    accessibilityLabel: language.text(
                        ko: "\(word) 단어장에서 보기",
                        en: "View \(word) in Vocabulary"
                    ),
                    action: onOpenVocab
                )
            }
        } else {
            Button(action: onSave) {
                Label(language.text(ko: "저장", en: "Save"), systemImage: "bookmark")
                    .font(typography.control)
                    .lineLimit(1)
            }
            .appButtonStyle(.saveWord)
            .disabled(isAddingWord)
            .help(language.text(ko: "단어장에 저장", en: "Save to Vocabulary"))
            .accessibilityLabel(
                language.text(ko: "\(word) 단어장에 저장", en: "Save \(word) to Vocabulary")
            )
        }
    }

    // MARK: - Loading Indicator

    private var loadingIndicator: some View {
        InlineStatus.progress(language.text(ko: "조회 중…", en: "Looking up…"))
    }

    // MARK: - Meaning Content

    private func meaningContent(_ info: WordMeaningInfo) -> some View {
        LabeledTextStack {
            LabeledText(
                language.text(ko: "의미", en: "Meaning"),
                info.meaning,
                emphasis: .strong
            )

            if !info.usage.isEmpty {
                LabeledText(language.text(ko: "용법", en: "Usage"), info.usage)
            }
        }
    }

    // MARK: - Parse Form Entries

    private struct FormEntry {
        let label: String
        let value: String
    }

    private func formTags(for info: WordMeaningInfo) -> [FormEntry] {
        var entries: [FormEntry] = []
        if let base = info.baseForm, !base.isEmpty {
            entries.append(
                FormEntry(
                    label: language.text(ko: "기본형", en: "Base"),
                    value: base
                )
            )
        }
        if let forms = info.forms, !forms.isEmpty {
            entries.append(contentsOf: parseFormEntries(forms))
        }
        return entries
    }

    private func parseFormEntries(_ forms: String) -> [FormEntry] {
        forms.components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .filter { $0.caseInsensitiveCompare(word) != .orderedSame }
            .compactMap { part in
                guard let colonIndex = part.firstIndex(of: ":") else {
                    return FormEntry(label: part, value: "")
                }
                let label = String(part[part.startIndex..<colonIndex])
                    .trimmingCharacters(in: .whitespaces)
                let value = String(part[part.index(after: colonIndex)...])
                    .trimmingCharacters(in: .whitespaces)
                return FormEntry(label: label, value: value)
            }
    }
}

// MARK: - Preview

#Preview("Dark") {
    WordMeaningPanelView(
        word: "beautiful",
        selectedWordMeaning: WordMeaningInfo(
            meaning: "Having qualities that delight the senses",
            usage: "Used as an adjective to describe something pleasing",
            forms: "comparative: more beautiful, superlative: most beautiful",
            baseForm: nil
        ),
        isLookingUpWord: false,
        isAddingWord: false,
        isSavedWord: false,
        sourceLanguage: "en",
        onSave: {},
        onOpenVocab: {}
    )
    .frame(width: 300, height: 200)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    WordMeaningPanelView(
        word: "beautiful",
        selectedWordMeaning: WordMeaningInfo(
            meaning: "Having qualities that delight the senses",
            usage: "Used as an adjective to describe something pleasing",
            forms: "comparative: more beautiful, superlative: most beautiful",
            baseForm: nil
        ),
        isLookingUpWord: false,
        isAddingWord: false,
        isSavedWord: true,
        sourceLanguage: "en",
        onSave: {},
        onOpenVocab: {}
    )
    .frame(width: 300, height: 200)
    .withTheme()
    .preferredColorScheme(.light)
}
