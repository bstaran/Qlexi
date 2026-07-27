import SwiftUI

internal enum DirectTranslationPhase: Equatable {
    case empty
    case loading
    case result
    case error

    internal static func resolve(
        isLoading: Bool,
        hasStreamingText: Bool,
        isStreaming: Bool,
        hasError: Bool,
        hasDisplayText: Bool
    ) -> DirectTranslationPhase {
        if isLoading && !hasStreamingText && !isStreaming { return .loading }
        if hasError { return .error }
        if hasDisplayText { return .result }
        return .empty
    }
}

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
            if viewModel.showsOCRLanguageControls {
                ocrTargetLanguageControls
            }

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
        .clipShape(RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous)
                .stroke(theme.borderColor, lineWidth: 1)
        )
        .shadow(color: theme.shadowColor, radius: 15, x: 0, y: 10)
    }

    // MARK: - Content Views

    private var ocrTargetLanguageControls: some View {
        HStack(alignment: .center, spacing: AppSpacing.small) {
            Text("Target")
                .font(AppTypography.supporting)
                .foregroundStyle(theme.textSecondary)

            Spacer(minLength: 0)

            Picker(
                "",
                selection: Binding(
                    get: { viewModel.lastResolvedTargetLanguage },
                    set: { viewModel.updateOCRTargetLanguage($0) }
                )
            ) {
                ForEach(LanguageConstants.targetOptions) { option in
                    Text(option.label).tag(option.id)
                }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .fixedSize()
            .accessibilityLabel("번역 대상 언어")
        }
    }

    @ViewBuilder
    private var contentView: some View {
        switch phase {
        case .loading:
            HStack(spacing: AppSpacing.small) {
                ProgressView()
                    .controlSize(.small)
                    .tint(theme.primaryColor)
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
            .transition(AppMotion.opacityTransition)
        case .error:
            if let error = viewModel.errorMessage {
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
                    .transition(AppMotion.opacityTransition)
            }
        case .result:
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
            .transition(AppMotion.opacityTransition)
        case .empty:
            Color.clear
                .frame(height: 0)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { height in
                    reportContentHeight(height)
                }
                .transition(AppMotion.opacityTransition)
        }
    }

    private var displayText: String {
        viewModel.translatedText.isEmpty
            ? viewModel.streamingText
            : viewModel.translatedText
    }

    private var phase: DirectTranslationPhase {
        DirectTranslationPhase.resolve(
            isLoading: viewModel.isLoading,
            hasStreamingText: !viewModel.streamingText.isEmpty,
            isStreaming: viewModel.isStreaming,
            hasError: viewModel.errorMessage != nil,
            hasDisplayText: !displayText.isEmpty
        )
    }

    private var showResultActions: Bool {
        let hasText = !viewModel.translatedText.isEmpty || !viewModel.streamingText.isEmpty
        return hasText && !viewModel.isLoading
    }

    private var actionButtons: some View {
        HStack(spacing: AppSpacing.xSmall) {
            if viewModel.isLoading {
                HUDIconButton(icon: "xmark.circle", help: "번역 취소", theme: theme) {
                    viewModel.cancelRequest()
                }
                .transition(AppMotion.opacityTransition)
            }

            Spacer()

            if allowsPin {
                HUDIconButton(
                    icon: isPinned ? "pin.fill" : "pin",
                    help: isPinned ? "고정 해제" : "계속 열기",
                    theme: theme
                ) {
                    isPinned.toggle()
                    onPinChange(isPinned)
                }
            }

            if showResultActions {
                Group {
                    HUDIconButton(icon: "speaker.wave.2", help: "번역 읽기", theme: theme) {
                        speakTranslation()
                    }

                    HUDIconButton(icon: "doc.on.doc", help: "번역 복사", theme: theme) {
                        viewModel.copyToClipboard()
                    }

                    HUDIconButton(
                        icon: "arrow.up.left.and.arrow.down.right",
                        help: "메인 창에서 열기",
                        theme: theme
                    ) {
                        onExpand()
                    }
                }
                .transition(AppMotion.opacityTransition)
            }

            HUDIconButton(icon: "xmark", help: "닫기", theme: theme) {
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
                    isHovered ? theme.brandPrimaryMuted : theme.buttonSecondaryBackground
                )
                .overlay(
                    RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
                        .stroke(theme.borderColor, lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous))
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
