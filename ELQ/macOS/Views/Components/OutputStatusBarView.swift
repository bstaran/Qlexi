//
//  OutputStatusBarView.swift
//  ELQ
//

import SwiftUI

struct OutputStatusBarView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    let aiProviderDisplayName: String
    let hasTranslation: Bool
    let isPlayingTranslation: Bool
    var onCopy: () -> Void
    var onSpeakTranslation: () -> Void

    var body: some View {
        HStack(spacing: AppSpacing.small) {
            if hasTranslation {
                Text("\(aiProviderDisplayName)로 번역됨")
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
            .help("번역 복사")
            .accessibilityLabel("번역 복사")

            Button(action: onSpeakTranslation) {
                Image(systemName: isPlayingTranslation ? "stop.fill" : "speaker.wave.2")
                    .font(typography.control)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.borderless)
            .help(isPlayingTranslation ? "읽기 중지" : "번역 읽기")
            .accessibilityLabel(isPlayingTranslation ? "읽기 중지" : "번역 읽기")
        }
    }
}
