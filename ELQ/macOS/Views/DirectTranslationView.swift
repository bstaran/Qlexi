import SwiftUI

/// 직접 번역 HUD 뷰
struct DirectTranslationView: View {
    @Environment(\.theme) private var theme
    @State private var isPinned = false

    var viewModel: DirectTranslationViewModel
    var allowsPin = true
    var onDismiss: () -> Void = {}
    var onPinChange: (Bool) -> Void = { _ in }
    var onExpand: () -> Void = {}
    var onContentSizeChange: (CGSize) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: DirectTranslationLayout.contentSpacing) {
            contentView

            actionButtons
        }
        .padding(DirectTranslationLayout.contentPadding)
        .frame(width: DirectTranslationLayout.width)
        .frame(
            minHeight: DirectTranslationLayout.minimumHeight,
            maxHeight: DirectTranslationLayout.maximumHeight
        )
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
                    .font(AppTypography.supporting)
                    .foregroundStyle(theme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.height
            } action: { height in
                reportContentHeight(height)
            }
        } else if let error = viewModel.errorMessage {
            Text(error)
                .font(AppTypography.supporting)
                .foregroundStyle(theme.statusError)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { height in
                    reportContentHeight(height)
                }
        } else {
            let displayText = viewModel.translatedText.isEmpty
                ? viewModel.streamingText
                : viewModel.translatedText
            if !displayText.isEmpty {
                ScrollView {
                    Text(displayText)
                        .font(AppTypography.body)
                        .foregroundStyle(theme.textPrimary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .onGeometryChange(for: CGFloat.self) { proxy in
                            proxy.size.height
                        } action: { height in
                            reportContentHeight(height)
                        }
                }
            } else {
                Color.clear
                    .frame(height: 0)
                    .onGeometryChange(for: CGFloat.self) { proxy in
                        proxy.size.height
                    } action: { height in
                        reportContentHeight(height)
                    }
            }
        }
    }

    private var showResultActions: Bool {
        let hasText = !viewModel.translatedText.isEmpty || !viewModel.streamingText.isEmpty
        return hasText && !viewModel.isLoading
    }

    private var actionButtons: some View {
        HStack(spacing: 4) {
            if viewModel.isLoading {
                HUDIconButton(icon: "xmark.circle", help: "Cancel translation", theme: theme) {
                    viewModel.cancelRequest()
                }
            }

            Spacer()

            if allowsPin {
                HUDIconButton(
                    icon: isPinned ? "pin.fill" : "pin",
                    help: isPinned ? "Unpin" : "Keep open",
                    theme: theme
                ) {
                    isPinned.toggle()
                    onPinChange(isPinned)
                }
            }

            if showResultActions {
                HUDIconButton(icon: "speaker.wave.2", help: "Speak translation", theme: theme) {
                    speakTranslation()
                }

                HUDIconButton(icon: "doc.on.doc", help: "Copy translation", theme: theme) {
                    viewModel.copyToClipboard()
                }

                HUDIconButton(
                    icon: "arrow.up.left.and.arrow.down.right",
                    help: "Open in main window",
                    theme: theme
                ) {
                    onExpand()
                }
            }

            HUDIconButton(icon: "xmark", help: "Close", theme: theme) {
                onDismiss()
            }
        }
    }

    // MARK: - Background

    private var hudBackground: some View {
        ZStack {
            VisualEffectView(
                material: .popover,
                blendingMode: .behindWindow
            )
            theme.glassPanelBackground.opacity(0.82)
        }
    }

    // MARK: - Actions

    private func reportContentHeight(_ height: CGFloat) {
        let panelHeight = DirectTranslationPanelLayout.panelHeight(forContentHeight: height)
        onContentSizeChange(
            CGSize(width: DirectTranslationLayout.width, height: panelHeight)
        )
    }

    private func speakTranslation() {
        let text = viewModel.translatedText.isEmpty ? viewModel.streamingText : viewModel.translatedText
        guard !text.isEmpty else { return }
        TTSService.shared.speak(text: text, languageCode: viewModel.lastResolvedTargetLanguage)
    }
}

// MARK: - HUD Icon Button

private struct HUDIconButton: View {
    let icon: String
    let help: String
    let theme: AnyThemeColors
    var action: () -> Void = {}

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(AppTypography.control)
                .foregroundStyle(isHovered ? theme.textPrimary : theme.textSecondary)
                .frame(
                    width: DirectTranslationLayout.actionSize,
                    height: DirectTranslationLayout.actionSize
                )
                .background(
                    isHovered ? theme.buttonSecondaryHover : theme.buttonSecondaryBackground
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(theme.borderColor, lineWidth: 1)
                )
                .cornerRadius(6)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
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
