//
//  InputPaneView.swift
//  ELQ
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

struct InputPaneView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.compactMode) private var compactMode
    @Binding var inputText: String
    let hasMessages: Bool
    var onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: AppSpacing.medium) {
            Text("원문")
                .font(typography.sectionTitle)
                .foregroundStyle(theme.textPrimary)

            ZStack(alignment: .topLeading) {
                TextEditor(text: $inputText)
                    .font(typography.body)
                    .foregroundStyle(theme.textPrimary)
                    .accessibilityLabel("Source text")
                    .accessibilityHint("Enter or paste text to translate")
                    .scrollContentBackground(.hidden)
                    .scrollIndicators(.never)
                    .background(Color.clear)
                    .padding(.horizontal, AppSpacing.small)
                    .padding(.vertical, AppSpacing.small)

                if inputText.isEmpty {
                    Text("번역할 텍스트를 입력하거나 붙여넣으세요…")
                        .font(typography.body)
                        .foregroundStyle(theme.textPlaceholder)
                        .padding(.horizontal, 13)
                        .padding(.top, AppSpacing.small)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack {
                Text("\(inputText.count)자")
                    .font(typography.metadata)
                    .foregroundStyle(theme.textSecondary)
                Spacer()

                if !inputText.isEmpty || hasMessages {
                    Button(action: onClear) {
                        Label("지우기", systemImage: "trash")
                            .font(typography.control)
                    }
                    .buttonStyle(.borderless)
                    .keyboardShortcut(.delete, modifiers: .command)
                    .help("원문 지우기")
                    .accessibilityLabel("Clear source text")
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
