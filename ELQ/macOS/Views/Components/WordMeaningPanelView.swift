//
//  WordMeaningPanelView.swift
//  ELQ
//
//  Extracted from MainPopoverView.swift
//

import AVFoundation
import SwiftUI

struct WordMeaningPanelView: View {
    @Environment(\.theme) private var theme
    let word: String
    let selectedWordMeaning: WordMeaningInfo?
    let isLookingUpWord: Bool
    let isAddingWord: Bool
    let isSavedWord: Bool
    let sourceLanguage: String
    var onSave: () -> Void
    var onOpenVocab: () -> Void

    @State private var ttsService = TTSService.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerRow

            if isLookingUpWord {
                loadingIndicator
                    .padding(.top, 8)
            } else if let info = selectedWordMeaning {
                meaningContent(info)
                    .padding(.top, 8)
            }
        }
        .padding(10)
        .background(theme.buttonSecondaryBackground.opacity(0.3))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(theme.borderColor, lineWidth: 1)
        )
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    // MARK: - Header Row

    private var headerRow: some View {
        HStack(alignment: .top) {
            FlowLayout(spacing: 6) {
                Text(word)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(theme.primaryColor)
                    .lineLimit(1)

                Button(action: {
                    if ttsService.isSpeaking && ttsService.currentText == word {
                        ttsService.stop()
                    } else {
                        ttsService.speakWord(word: word, languageCode: sourceLanguage)
                    }
                }) {
                    Image(systemName: ttsService.isSpeaking && ttsService.currentText == word
                          ? "stop.fill" : "speaker.wave.2")
                        .font(.system(size: 11))
                        .foregroundColor(theme.textTertiary)
                }
                .buttonStyle(.plain)
                .help("Pronounce")

                if let info = selectedWordMeaning,
                   let base = info.baseForm, !base.isEmpty {
                    Text("(\(base))")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(theme.textSecondary)
                        .lineLimit(1)
                }

                if let info = selectedWordMeaning,
                   let forms = info.forms, !forms.isEmpty {
                    ForEach(Array(parseFormEntries(forms).enumerated()), id: \.offset) { _, entry in
                        formEntryView(entry)
                    }
                }
            }

            Spacer(minLength: 8)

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
                HStack(spacing: 4) {
                    Image(systemName: "character.book.closed")
                        .font(.system(size: 11))
                    Text("Vocab")
                        .font(.system(size: 11, weight: .medium))
                        .lineLimit(1)
                }
                .foregroundColor(theme.primaryColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(theme.buttonSecondaryBackground.opacity(0.5))
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(theme.borderColor, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        } else {
            Button(action: onSave) {
                HStack(spacing: 4) {
                    Image(systemName: "square.and.arrow.down")
                        .font(.system(size: 11))
                    Text("Save")
                        .font(.system(size: 11, weight: .medium))
                        .lineLimit(1)
                }
                .foregroundColor(isAddingWord ? theme.textTertiary : theme.primaryColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(theme.buttonSecondaryBackground.opacity(0.5))
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(theme.borderColor, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .disabled(isAddingWord)
        }
    }

    // MARK: - Loading Indicator

    private var loadingIndicator: some View {
        HStack(spacing: 4) {
            ProgressView()
                .scaleEffect(0.5)
                .tint(theme.primaryColor)
            Text("Looking up...")
                .font(.system(size: 11))
                .foregroundColor(theme.textTertiary)
        }
    }

    // MARK: - Meaning Content

    private func meaningContent(_ info: WordMeaningInfo) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            meaningSection(label: "Meaning", content: info.meaning)

            if !info.usage.isEmpty {
                meaningSection(label: "Usage", content: info.usage)
            }
        }
    }

    // MARK: - Meaning Section

    private func meaningSection(label: String, content: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(theme.textTertiary)
                .tracking(1.0)
                .lineLimit(1)

            Text(content)
                .font(.system(size: 11))
                .foregroundColor(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Forms Labels

    private func formEntryView(_ entry: FormEntry) -> some View {
        HStack(spacing: 3) {
            Text(entry.label)
                .font(.system(size: 8, weight: .bold))
                .foregroundColor(theme.primaryColor)
                .padding(.horizontal, 4)
                .padding(.vertical, 1)
                .background(theme.primaryColor.opacity(0.15))
                .cornerRadius(3)
                .lineLimit(1)

            Text(entry.value)
                .font(.system(size: 9, weight: .medium))
                .foregroundColor(theme.textTertiary)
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
