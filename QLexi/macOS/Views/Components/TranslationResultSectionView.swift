//
//  TranslationResultSectionView.swift
//  QLexi
//

import SwiftUI

internal enum TranslationResultPhase: Equatable {
    case streaming
    case result
    case loading
    case error
    case ready

    internal static func resolve(
        isStreaming: Bool,
        hasResult: Bool,
        isLoading: Bool,
        hasError: Bool
    ) -> TranslationResultPhase {
        if isStreaming { return .streaming }
        if hasResult { return .result }
        if isLoading { return .loading }
        if hasError { return .error }
        return .ready
    }
}

struct TranslationResultSectionView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    let isStreaming: Bool
    let streamingText: String
    let lastTranslationText: String?
    let isLoading: Bool
    let errorMessage: String?
    var onCancel: () -> Void

    private var phase: TranslationResultPhase {
        TranslationResultPhase.resolve(
            isStreaming: isStreaming,
            hasResult: lastTranslationText != nil,
            isLoading: isLoading,
            hasError: errorMessage != nil
        )
    }

    @ViewBuilder
    var body: some View {
        switch phase {
        case .streaming:
            streamingSection
                .transition(AppMotion.opacityTransition)
        case .result:
            if let lastTranslationText {
                Text(lastTranslationText)
                    .font(typography.body)
                    .foregroundStyle(theme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                    .transition(AppMotion.opacityTransition)
            }
        case .loading:
            loadingSection
                .transition(AppMotion.opacityTransition)
        case .error:
            if let errorMessage {
                Label(errorMessage, systemImage: "exclamationmark.triangle")
                    .font(typography.supporting)
                    .foregroundStyle(theme.statusError)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(AppMotion.opacityTransition)
            }
        case .ready:
            ContentUnavailableView(
                language.text(ko: "번역 준비 완료", en: "Ready to Translate"),
                systemImage: "text.bubble"
            )
            .frame(maxWidth: .infinity, minHeight: 160)
            .transition(AppMotion.opacityTransition)
        }
    }

    // MARK: - Streaming Section

    private var streamingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(streamingText)
                .font(typography.body)
                .foregroundStyle(theme.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)

            HStack(spacing: 6) {
                ProgressView()
                    .controlSize(.small)

                Button(action: onCancel) {
                    Label(language.text(ko: "중지", en: "Stop"), systemImage: "stop.circle")
                        .font(typography.control)
                }
                .buttonStyle(.borderless)
                .help(language.text(ko: "번역 중지", en: "Stop translating"))
                .accessibilityLabel(language.text(ko: "번역 중지", en: "Stop translating"))
            }
        }
    }

    // MARK: - Loading Section

    private var loadingSection: some View {
        ProgressView(language.text(ko: "번역 중…", en: "Translating…"))
            .font(typography.supporting)
            .foregroundStyle(theme.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
