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
                    .lineSpacing(typography.bodyLineSpacing)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                    .transition(AppMotion.opacityTransition)
            }
        case .loading:
            loadingSection
                .transition(AppMotion.opacityTransition)
        case .error:
            if let errorMessage {
                InlineStatus.error(errorMessage)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(AppMotion.opacityTransition)
            }
        case .ready:
            Text(
                language.text(
                    ko: "번역 결과가 여기에 표시됩니다",
                    en: "Translation appears here"
                )
            )
            .font(typography.body)
            .foregroundStyle(theme.textPlaceholder)
            .lineSpacing(typography.bodyLineSpacing)
            .frame(maxWidth: .infinity, alignment: .leading)
            .transition(AppMotion.opacityTransition)
        }
    }

    // MARK: - Streaming Section

    private var streamingSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            Text(streamingText)
                .font(typography.body)
                .foregroundStyle(theme.textPrimary)
                .lineSpacing(typography.bodyLineSpacing)
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)

            HStack(spacing: AppSpacing.small) {
                ProgressView()
                    .controlSize(.small)

                Button(action: onCancel) {
                    Label(language.text(ko: "중지", en: "Stop"), systemImage: "stop.circle")
                        .font(typography.control)
                }
                .appButtonStyle(.lightweight)
                .help(language.text(ko: "번역 중지", en: "Stop translating"))
                .accessibilityLabel(language.text(ko: "번역 중지", en: "Stop translating"))
            }
        }
    }

    // MARK: - Loading Section

    private var loadingSection: some View {
        InlineStatus.progress(language.text(ko: "번역 중…", en: "Translating…"))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
