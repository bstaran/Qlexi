import SwiftUI

/// 직접 번역 HUD 뷰 (스티치 디자인 기반)
struct DirectTranslationView: View {
    @Environment(\.theme) private var theme
    var viewModel: DirectTranslationViewModel
    var onDismiss: () -> Void = {}
    var onExpand: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            contentView

            if showActionButtons {
                HStack(spacing: 4) {
                    Spacer()

                    HUDIconButton(icon: "speaker.wave.2", theme: theme) {
                        speakTranslation()
                    }

                    HUDIconButton(icon: "doc.on.doc", theme: theme) {
                        viewModel.copyToClipboard()
                    }

                    HUDIconButton(icon: "arrow.up.left.and.arrow.down.right", theme: theme) {
                        onExpand()
                    }
                }
            }
        }
        .padding(12)
        .frame(width: 280)
        .frame(minHeight: 80, maxHeight: 300)
        .fixedSize(horizontal: false, vertical: true)
        .background(hudBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(theme.borderColor, lineWidth: 1)
        )
        .shadow(color: theme.shadowColor, radius: 15, x: 0, y: 10)
    }

    // MARK: - Content Views

    @ViewBuilder
    private var contentView: some View {
        if viewModel.isLoading && viewModel.streamingText.isEmpty && !viewModel.isStreaming {
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                    .tint(theme.textSecondary)
                Text("번역 중...")
                    .font(.system(size: 13))
                    .foregroundColor(theme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else if let error = viewModel.errorMessage {
            Text(error)
                .font(.system(size: 13))
                .foregroundColor(theme.statusError)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            let displayText = viewModel.translatedText.isEmpty
                ? viewModel.streamingText
                : viewModel.translatedText
            if !displayText.isEmpty {
                ScrollView {
                    Text(displayText)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(theme.primaryColor)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private var showActionButtons: Bool {
        let hasText = !viewModel.translatedText.isEmpty || !viewModel.streamingText.isEmpty
        return hasText && !viewModel.isLoading
    }

    // MARK: - Background

    private var hudBackground: some View {
        ZStack {
            VisualEffectView(
                material: .hudWindow,
                blendingMode: .behindWindow
            )
            theme.glassPanelBackground.opacity(0.75)
        }
    }

    // MARK: - Actions

    private func speakTranslation() {
        let text = viewModel.translatedText.isEmpty ? viewModel.streamingText : viewModel.translatedText
        guard !text.isEmpty else { return }
        let targetLanguage = UserDefaults.standard.string(forKey: "targetLanguage") ?? "en"
        TTSService.shared.speak(text: text, languageCode: targetLanguage)
    }
}

// MARK: - HUD Icon Button

private struct HUDIconButton: View {
    let icon: String
    let theme: AnyThemeColors
    var action: () -> Void = {}

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 11))
                .foregroundColor(isHovered ? theme.textPrimary : theme.textTertiary)
                .frame(width: 24, height: 24)
                .background(theme.buttonSecondaryBackground.opacity(0.3))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(theme.borderColor, lineWidth: 1)
                )
                .cornerRadius(6)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Preview

#Preview("Dark") {
    DirectTranslationView(viewModel: DirectTranslationViewModel())
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    DirectTranslationView(viewModel: DirectTranslationViewModel())
        .withTheme()
        .preferredColorScheme(.light)
}
