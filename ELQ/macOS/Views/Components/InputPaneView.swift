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
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                TextEditor(text: $inputText)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundColor(theme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .scrollIndicators(.never)
                    .background(Color.clear)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 8)

                if inputText.isEmpty {
                    Text("Type or paste text to translate...")
                        .font(.system(size: 15))
                        .foregroundColor(theme.textPlaceholder)
                        .padding(.horizontal, 13)
                        .padding(.top, 8)
                        .allowsHitTesting(false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack {
                Text("\(inputText.count) / 2000")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(theme.textTertiary)
                Spacer()

                if hasMessages {
                    Button(action: onClear) {
                        Image(systemName: "trash")
                            .font(.system(size: 14))
                            .foregroundColor(theme.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.delete, modifiers: .command)
                    .help("Clear")
                }

                Button(action: {}) {
                    Image(systemName: "mic")
                        .font(.system(size: 14))
                        .foregroundColor(theme.textTertiary)
                }
                .buttonStyle(.plain)
                .help("Voice input")
            }
            .padding(.top, 8)
        }
        .padding(compactMode ? 10 : 16)
    }
}

// MARK: - Preview

#Preview("Dark") {
    InputPaneView(
        inputText: .constant("Hello, how are you?"),
        hasMessages: true,
        onClear: {}
    )
    .frame(width: 360, height: 200)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    InputPaneView(
        inputText: .constant("Hello, how are you?"),
        hasMessages: true,
        onClear: {}
    )
    .frame(width: 360, height: 200)
    .withTheme()
    .preferredColorScheme(.light)
}
