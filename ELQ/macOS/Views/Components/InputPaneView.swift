//
//  InputPaneView.swift
//  ELQ
//
//  Extracted from MainPopoverView.swift
//

import SwiftUI

struct InputPaneView: View {
    @Environment(\.theme) private var theme
    @Environment(\.compactMode) private var compactMode
    @Binding var inputText: String
    let hasMessages: Bool
    var onClear: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Source text")
                .font(AppTypography.sectionTitle)
                .foregroundStyle(theme.textPrimary)

            ZStack(alignment: .topLeading) {
                TextEditor(text: $inputText)
                    .font(AppTypography.body)
                    .foregroundStyle(theme.textPrimary)
                    .accessibilityLabel("Source text")
                    .accessibilityHint("Enter or paste text to translate")
                    .scrollContentBackground(.hidden)
                    .scrollIndicators(.never)
                    .background(Color.clear)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 8)

                if inputText.isEmpty {
                    Text("Type or paste text to translate...")
                        .font(AppTypography.body)
                        .foregroundStyle(theme.textPlaceholder)
                        .padding(.horizontal, 13)
                        .padding(.top, 8)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack {
                Text("\(inputText.count) characters")
                    .font(AppTypography.metadata)
                    .foregroundStyle(theme.textSecondary)
                Spacer()

                if !inputText.isEmpty || hasMessages {
                    Button(action: onClear) {
                        Label("Clear", systemImage: "trash")
                            .font(AppTypography.control)
                    }
                    .buttonStyle(.borderless)
                    .keyboardShortcut(.delete, modifiers: .command)
                    .help("Clear source text")
                    .accessibilityLabel("Clear source text")
                }
            }
        }
        .padding(compactMode ? 10 : 16)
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
