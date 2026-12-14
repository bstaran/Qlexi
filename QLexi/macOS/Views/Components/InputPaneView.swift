//
//  InputPaneView.swift
//  QLexi
//
//  Extracted from MainPopoverView.swift
//

import AppKit
import SwiftUI

struct InputPaneView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.compactMode) private var compactMode
    @Environment(\.appLanguage) private var language
    @Binding var inputText: String
    let hasMessages: Bool
    var onClear: () -> Void

    internal static let textEditorLineFragmentPadding: CGFloat = NSTextContainer().lineFragmentPadding

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            SectionHeader(language.text(ko: "원문", en: "Source"))

            ZStack(alignment: .topLeading) {
                TextEditor(text: $inputText)
                    .font(typography.body)
                    .foregroundStyle(theme.textPrimary)
                    .lineSpacing(typography.bodyLineSpacing)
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
                    .padding(.horizontal, -Self.textEditorLineFragmentPadding)

                if inputText.isEmpty {
                    Text(
                        language.text(
                            ko: "번역할 텍스트를 입력하거나 붙여넣으세요…",
                            en: "Enter or paste text to translate…"
                        )
                    )
                        .font(typography.body)
                        .foregroundStyle(theme.textPlaceholder)
                        .lineSpacing(typography.bodyLineSpacing)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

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
                    .appButtonStyle(.lightweight)
                    .foregroundStyle(theme.textSecondary)
                    .keyboardShortcut(.delete, modifiers: .command)
                    .help(language.text(ko: "원문 지우기", en: "Clear source text"))
                    .accessibilityLabel(language.text(ko: "원문 지우기", en: "Clear source text"))
                }
            }
            .frame(minHeight: AppLayout.controlMedium)
        }
        .padding(compactMode ? AppSpacing.large : AppSpacing.xLarge)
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
