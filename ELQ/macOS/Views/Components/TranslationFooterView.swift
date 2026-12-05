//
//  TranslationFooterView.swift
//  ELQ
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

struct TranslationFooterView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.compactMode) private var compactMode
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
                        Label("중지", systemImage: "stop.circle.fill")
                            .font(typography.control)
                    }
                )
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(theme.statusError)
                .help("스트리밍 중지")
            } else {
                Button(action: onTranslate) {
                    Label("번역", systemImage: "sparkles")
                        .font(typography.control)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(theme.primaryColor)
                .disabled(inputText.isEmpty || isLoading)
                .keyboardShortcut(.return, modifiers: .command)
                .help("번역 (Cmd+Return)")
            }
        }
        .padding(.horizontal, compactMode ? AppSpacing.small + 2 : AppSpacing.large)
        .padding(.vertical, compactMode ? AppSpacing.small : AppSpacing.medium)
        .background(theme.footerBackground)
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
