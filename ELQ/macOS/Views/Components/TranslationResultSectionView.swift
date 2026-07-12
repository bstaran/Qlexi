//
//  TranslationResultSectionView.swift
//  ELQ
//

import SwiftUI

struct TranslationResultSectionView: View {
    @Environment(\.theme) private var theme
    let isStreaming: Bool
    let streamingText: String
    let lastTranslationText: String?
    let isLoading: Bool
    let errorMessage: String?
    var onCancel: () -> Void

    var body: some View {
        if isStreaming {
            streamingSection
        } else if let lastTranslationText {
            Text(lastTranslationText)
                .font(AppTypography.body)
                .foregroundStyle(theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
        } else if isLoading {
            loadingSection
        } else if let errorMessage {
            Label(errorMessage, systemImage: "exclamationmark.triangle")
                .font(AppTypography.supporting)
                .foregroundStyle(theme.statusError)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            ContentUnavailableView(
                "Ready to Translate",
                systemImage: "text.bubble"
            )
            .frame(maxWidth: .infinity, minHeight: 160)
        }
    }

    // MARK: - Streaming Section

    private var streamingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(streamingText)
                .font(AppTypography.body)
                .foregroundStyle(theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)

            HStack(spacing: 6) {
                ProgressView()
                    .controlSize(.small)
                    .tint(theme.primaryColor)

                Button(action: onCancel) {
                    Label("Stop", systemImage: "stop.circle")
                        .font(AppTypography.control)
                }
                .buttonStyle(.borderless)
                .help("Stop translating")
                .accessibilityLabel("Stop translating")
            }
        }
    }

    // MARK: - Loading Section

    private var loadingSection: some View {
        ProgressView("Translating…")
            .font(AppTypography.supporting)
            .tint(theme.primaryColor)
            .foregroundStyle(theme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
