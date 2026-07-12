//
//  TranslationFooterView.swift
//  ELQ
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

struct TranslationFooterView: View {
    @Environment(\.theme) private var theme
    @Environment(\.compactMode) private var compactMode
    let inputText: String
    let isLoading: Bool
    var isStreaming: Bool = false
    var onTranslate: () -> Void
    var onCancel: (() -> Void)?

    var body: some View {
        HStack(spacing: 12) {
            Spacer()

            if isStreaming {
                Button(
                    action: { onCancel?() },
                    label: {
                        Label("Stop", systemImage: "stop.circle.fill")
                            .font(.system(size: 13, weight: .semibold))
                    }
                )
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(theme.statusError)
                .help("Stop streaming")
            } else {
                Button(action: onTranslate) {
                    Label("Translate", systemImage: "sparkles")
                        .font(.system(size: 13, weight: .semibold))
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(theme.primaryColor)
                .disabled(inputText.isEmpty || isLoading)
                .keyboardShortcut(.return, modifiers: .command)
                .help("Translate (Cmd+Return)")
            }
        }
        .padding(.horizontal, compactMode ? 10 : 16)
        .padding(.vertical, compactMode ? 8 : 12)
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
