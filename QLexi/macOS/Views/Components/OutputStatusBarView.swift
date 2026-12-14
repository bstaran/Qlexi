//
//  OutputStatusBarView.swift
//  QLexi
//

import SwiftUI

struct OutputStatusBarView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    let aiProviderDisplayName: String
    let hasTranslation: Bool
    let isPlayingTranslation: Bool
    var onCopy: () -> Void
    var onSpeakTranslation: () -> Void

    var body: some View {
        HStack(spacing: AppSpacing.small) {
            if hasTranslation {
                Text(
                    language.text(
                        ko: "\(aiProviderDisplayName)로 번역됨",
                        en: "Translated by \(aiProviderDisplayName)"
                    )
                )
                    .font(typography.metadata)
                    .foregroundStyle(theme.textSecondary)
            }

            Spacer()

            if hasTranslation {
                actionButtons
            }
        }
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: AppSpacing.small) {
            Button(action: onCopy) {
                Image(systemName: "doc.on.doc")
                    .font(typography.control)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(theme.textSecondary)
            .help(language.text(ko: "번역 복사", en: "Copy translation"))
            .accessibilityLabel(language.text(ko: "번역 복사", en: "Copy translation"))

            Button(action: onSpeakTranslation) {
                Image(systemName: isPlayingTranslation ? "stop.fill" : "speaker.wave.2")
                    .font(typography.control)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(isPlayingTranslation ? theme.brandPrimary : theme.textSecondary)
            .help(
                isPlayingTranslation
                    ? language.text(ko: "읽기 중지", en: "Stop speaking")
                    : language.text(ko: "번역 읽기", en: "Speak translation")
            )
            .accessibilityLabel(
                isPlayingTranslation
                    ? language.text(ko: "읽기 중지", en: "Stop speaking")
                    : language.text(ko: "번역 읽기", en: "Speak translation")
            )
        }
    }
}
