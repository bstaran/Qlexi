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
            Text(
                language.text(
                    ko: "\(aiProviderDisplayName)로 번역됨",
                    en: "Translated by \(aiProviderDisplayName)"
                )
            )
            .font(typography.metadata)
            .foregroundStyle(theme.textSecondary)

            Spacer()

            actionButtons
        }
        .opacity(hasTranslation ? 1 : 0)
        .allowsHitTesting(hasTranslation)
        .disabled(!hasTranslation)
        .accessibilityHidden(!hasTranslation)
        .animation(AppMotion.stateChangeAnimation, value: hasTranslation)
        .frame(minHeight: AppLayout.controlMedium)
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        IconButtonGroup {
            IconButton(
                "doc.on.doc",
                help: language.text(ko: "번역 복사", en: "Copy translation"),
                action: onCopy
            )

            IconButton(
                isPlayingTranslation ? "stop.fill" : "speaker.wave.2",
                help: isPlayingTranslation
                    ? language.text(ko: "읽기 중지", en: "Stop speaking")
                    : language.text(ko: "번역 읽기", en: "Speak translation"),
                isOn: isPlayingTranslation,
                action: onSpeakTranslation
            )
        }
    }
}
