//
//  InputPaneView.swift
//  QLexi
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

struct InputPaneView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.compactMode) private var compactMode
    @Environment(\.appLanguage) private var language
    @Binding var inputText: String
    let hasMessages: Bool
    var onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.medium) {
            Text(language.text(ko: "원문", en: "Source"))
                .font(typography.sectionTitle)
                .foregroundStyle(theme.textPrimary)

            ZStack(alignment: .topLeading) {
                TextEditor(text: $inputText)
                    .font(typography.body)
                    .foregroundStyle(theme.textPrimary)
                    .accessibilityLabel(language.text(ko: "원문", en: "Source text"))
                    .accessibilityHint(
                        language.text(
                            ko: "번역할 텍스트를 입력하거나 붙여넣으세요",
                            en: "Enter or paste text to translate"
                        )
                    )
                    .scrollContentBackground(.hidden)
                    .scrollIndicators(.never)
                    .background(Color.clear)
                    .padding(.horizontal, AppSpacing.small)
                    .padding(.vertical, AppSpacing.small)

                if inputText.isEmpty {
                    Text(
                        language.text(
                            ko: "번역할 텍스트를 입력하거나 붙여넣으세요…",
                            en: "Enter or paste text to translate…"
                        )
                    )
                        .font(typography.body)
                        .foregroundStyle(theme.textPlaceholder)
                        .padding(.horizontal, 13)
                        .padding(.top, AppSpacing.small)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .liquidGlassPanel(
                cornerRadius: GlassRadius.medium,
                tintColor: theme.inputBackground.opacity(0.82),
                fallbackFill: theme.inputBackground
            )

            HStack {
                Text(
                    language.text(
                        ko: "\(inputText.count)자",
                        en: "\(inputText.count) chars"
                    )
                )
                    .font(typography.metadata)
                    .foregroundStyle(theme.textSecondary)
                Spacer()

                if !inputText.isEmpty || hasMessages {
                    Button(action: onClear) {
                        Label(language.text(ko: "지우기", en: "Clear"), systemImage: "trash")
                            .font(typography.control)
                    }
                    .buttonStyle(.borderless)
                    .keyboardShortcut(.delete, modifiers: .command)
                    .help(language.text(ko: "원문 지우기", en: "Clear source text"))
                    .accessibilityLabel(language.text(ko: "원문 지우기", en: "Clear source text"))
                }
            }
        }
        .padding(compactMode ? AppSpacing.small + 2 : AppSpacing.large)
        .background(theme.inputBackground)
    }
}

// MARK: - Preview

#Preview("Dark") {
    InputPaneView(
        inputText: .constant("Hello, how are you?"),
        hasMessages: true
    ) {}
    .frame(width: 360, height: 200)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    InputPaneView(
        inputText: .constant("Hello, how are you?"),
        hasMessages: true
    ) {}
    .frame(width: 360, height: 200)
    .withTheme()
    .preferredColorScheme(.light)
}
