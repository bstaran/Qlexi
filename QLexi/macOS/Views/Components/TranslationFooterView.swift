//
//  TranslationFooterView.swift
//  QLexi
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

struct TranslationFooterView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.compactMode) private var compactMode
    @Environment(\.appLanguage) private var language
    let inputText: String
    let isLoading: Bool
    var isStreaming: Bool = false
    var onTranslate: () -> Void
    var onCancel: (() -> Void)?

    var body: some View {
        HStack(spacing: AppSpacing.medium) {
            Spacer()

            if isStreaming {
                Button(
                    action: { onCancel?() },
                    label: {
                        Label(language.text(ko: "중지", en: "Stop"), systemImage: "stop.circle.fill")
                            .font(typography.control)
                    }
                )
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(theme.statusError)
                .help(language.text(ko: "스트리밍 중지", en: "Stop streaming"))
            } else {
                Button(action: onTranslate) {
                    Label(language.text(ko: "번역", en: "Translate"), systemImage: "sparkles")
                        .font(typography.control)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(theme.primaryColor)
                .disabled(inputText.isEmpty || isLoading)
                .keyboardShortcut(.return, modifiers: .command)
                .help(language.text(ko: "번역 (Cmd+Return)", en: "Translate (Cmd+Return)"))
            }
        }
        .padding(.horizontal, compactMode ? AppSpacing.small + 2 : AppSpacing.large)
        .padding(.vertical, compactMode ? AppSpacing.small : AppSpacing.medium)
        .liquidGlassPane(fallbackFill: theme.footerBackground)
        .overlay(Rectangle().fill(theme.borderColor).frame(height: 1), alignment: .top)
    }
}

// MARK: - Preview

#Preview("Dark") {
    TranslationFooterView(
        inputText: "Hello, world!",
        isLoading: false,
        onTranslate: previewTranslationAction
    )
    .frame(width: 360, height: 60)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    TranslationFooterView(
        inputText: "Hello, world!",
        isLoading: false,
        onTranslate: previewTranslationAction
    )
    .frame(width: 360, height: 60)
    .withTheme()
    .preferredColorScheme(.light)
}

private func previewTranslationAction() {}
