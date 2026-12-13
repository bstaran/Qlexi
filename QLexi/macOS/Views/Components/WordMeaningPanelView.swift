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
    var onSave: () -> Void
    var onOpenVocab: () -> Void
    /// Floating window hosts already provide the glass surface and window
    /// shadow, so the hosted card skips its own glass panel there.
    var usesGlassPanel = true

    @State private var ttsService = TTSService.shared

    var body: some View {
        panelSurface
            .transition(
                AppMotion.subtleTransition(
                    reduceMotion: accessibilityReduceMotion,
                    offset: 6
                )
            )
    }

    @ViewBuilder
    private var panelSurface: some View {
        if usesGlassPanel {
            panelContent
                .liquidGlassPanel(
                    cornerRadius: GlassRadius.small,
                    tintColor: theme.cardBackground,
                    fallbackFill: theme.cardBackground
                )
        } else {
            panelContent
                .background(theme.cardBackground)
                .cornerRadius(GlassRadius.small)
                .overlay(
                    RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                        .stroke(theme.borderColor, lineWidth: 1)
                )
        }
    }

    private var panelContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerRow

            if isLookingUpWord {
                loadingIndicator
                    .padding(.top, AppSpacing.small)
                    .transition(AppMotion.opacityTransition)
            } else if let info = selectedWordMeaning {
                meaningContent(info)
                    .padding(.top, AppSpacing.small)
                    .transition(AppMotion.opacityTransition)
            }
        }
        .padding(AppSpacing.small + 2)
    }

    // MARK: - Header Row

    private var headerRow: some View {
        HStack(alignment: .top) {
            FlowLayout(spacing: AppSpacing.xSmall + 2) {
                Text(word)
                    .font(typography.sectionTitle)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)

                Button(
                    action: {
                        if ttsService.isSpeaking && ttsService.currentText == word {
                            ttsService.stop()
                        } else {
                            ttsService.speakWord(word: word, languageCode: sourceLanguage)
                        }
                    },
                    label: {
                        Image(systemName: ttsService.isSpeaking && ttsService.currentText == word
                              ? "stop.fill" : "speaker.wave.2")
                            .font(typography.control)
                            .frame(width: 28, height: 28)
                    }
                )
                .buttonStyle(.borderless)
                .help(language.text(ko: "\(word) 발음 듣기", en: "Pronounce \(word)"))
                .accessibilityLabel(language.text(ko: "\(word) 발음 듣기", en: "Pronounce \(word)"))

                if let info = selectedWordMeaning,
                   let base = info.baseForm, !base.isEmpty {
                    Text("(\(base))")
                        .font(typography.supporting)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(1)
                }

                if let info = selectedWordMeaning,
                   let forms = info.forms, !forms.isEmpty {
                    ForEach(Array(parseFormEntries(forms).enumerated()), id: \.offset) { _, entry in
                        formEntryView(entry)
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
            Button(action: onOpenVocab) {
                Label(language.text(ko: "단어장", en: "Vocabulary"), systemImage: "character.book.closed")
                    .font(typography.control)
                    .lineLimit(1)
            }
            .buttonStyle(.borderless)
            .help(language.text(ko: "단어장에서 보기", en: "View in Vocabulary"))
            .accessibilityLabel(language.text(ko: "\(word) 단어장에서 보기", en: "View \(word) in Vocabulary"))
        } else {
            Button(action: onSave) {
                Label(language.text(ko: "저장", en: "Save"), systemImage: "square.and.arrow.down")
                    .font(typography.control)
                    .lineLimit(1)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .tint(theme.brandPrimary)
            .disabled(isAddingWord)
            .help(language.text(ko: "단어장에 저장", en: "Save to Vocabulary"))
            .accessibilityLabel(language.text(ko: "\(word) 단어장에 저장", en: "Save \(word) to Vocabulary"))
        }
    }

    // MARK: - Loading Indicator

    private var loadingIndicator: some View {
        ProgressView(language.text(ko: "조회 중…", en: "Looking up…"))
            .font(typography.supporting)
            .controlSize(.small)
            .foregroundStyle(theme.textSecondary)
    }

    // MARK: - Meaning Content

    private func meaningContent(_ info: WordMeaningInfo) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.small + 2) {
            meaningSection(label: language.text(ko: "의미", en: "Meaning"), content: info.meaning)

            if !info.usage.isEmpty {
                meaningSection(label: language.text(ko: "용법", en: "Usage"), content: info.usage)
            }
        }
    }

    // MARK: - Meaning Section

    private func meaningSection(label: String, content: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)
                .lineLimit(1)

            Text(content)
                .font(typography.supporting)
                .foregroundStyle(theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Forms Labels

    private func formEntryView(_ entry: FormEntry) -> some View {
        HStack(spacing: 3) {
            Text(entry.label)
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, AppSpacing.xSmall)
                .padding(.vertical, 1)
                .background(theme.hoverOverlay)
                .cornerRadius(3)
                .lineLimit(1)

            Text(entry.value)
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)
                .lineLimit(1)
        }
        .fixedSize()
    }

    // MARK: - Parse Form Entries

    private struct FormEntry {
        let label: String
        let value: String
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
        isSavedWord: false,
        sourceLanguage: "en",
        onSave: {},
        onOpenVocab: {}
    )
    .frame(width: 300, height: 200)
    .withTheme()
    .preferredColorScheme(.light)
}
