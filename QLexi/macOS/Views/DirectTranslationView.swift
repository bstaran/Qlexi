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
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPinned = false

    var viewModel: DirectTranslationViewModel
    var allowsPin = true
    var onDismiss: () -> Void = {}
    var onPinChange: (Bool) -> Void = { _ in }
    var onExpand: () -> Void = {}
    var onOpenVocabulary: (String) -> Void = { _ in }
    var onWordTap: (String) -> Void = { _ in }
    var onOriginalTextVisibilityChange: (Bool) -> Void = { _ in }
    var onContentSizeChange: (CGSize) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: DirectTranslationLayout.contentSpacing) {
            // Target 행 + 본문을 함께 측정한다. 하단 액션 행은 레이아웃 공식의 actionSize로 별도 가산된다.
            ScrollView {
                VStack(alignment: .leading, spacing: DirectTranslationLayout.contentSpacing) {
                    if viewModel.showsOCRLanguageControls {
                        ocrLanguageControls
                    }

                    contentView
                }
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { height in
                    reportContentHeight(height)
                }
            }

            actionButtons
        }
        .padding(DirectTranslationLayout.contentPadding)
        .frame(width: DirectTranslationLayout.width)
        .frame(
            minHeight: DirectTranslationLayout.minimumHeight,
            maxHeight: DirectTranslationLayout.maximumHeight
        )
        .background(hudBackground)
        .liquidGlassSurface(in: hudSurfaceShape)
    }

    // MARK: - Content Views

    private var ocrLanguageControls: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            ocrLanguagePickerRow(title: language.text(ko: "인식 언어", en: "Recognition Language")) {
                Picker(
                    "",
                    selection: Binding(
                        get: {
                            viewModel.captureContext?.recognitionPreset
                                ?? OCRRecognitionPreset.default
                        },
                        set: { viewModel.updateOCRRecognitionPreset($0) }
                    )
                ) {
                    ForEach(OCRRecognitionPreset.allCases) { preset in
                        Text(preset.displayName(in: language)).tag(preset)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
                .accessibilityLabel(language.text(ko: "인식 언어", en: "Recognition Language"))
            }

            ocrLanguagePickerRow(title: language.text(ko: "번역 언어", en: "Translation Target")) {
                Picker(
                    "",
                    selection: Binding(
                        get: { viewModel.lastResolvedTargetLanguage },
                        set: { viewModel.updateOCRTargetLanguage($0) }
                    )
                ) {
                    ForEach(LanguageConstants.targetOptions) { option in
                        Text(option.label(in: language)).tag(option.id)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .fixedSize()
                .accessibilityLabel(language.text(ko: "번역 언어", en: "Translation Target"))
            }
        }
    }

    private func ocrLanguagePickerRow<Content: View>(
        title: String,
        @ViewBuilder control: () -> Content
    ) -> some View {
        HStack(alignment: .center, spacing: AppSpacing.small) {
            Text(title)
                .font(typography.supporting)
                .foregroundStyle(theme.textSecondary)

            Spacer(minLength: 0)

            control()
        }
    }

    @ViewBuilder
    private var contentView: some View {
        switch phase {
        case .loading:
            HStack(spacing: AppSpacing.small) {
                ProgressView()
                    .controlSize(.small)
                Text(language.text(ko: "번역 중...", en: "Translating..."))
                    .font(typography.supporting)
                    .foregroundStyle(theme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .transition(AppMotion.opacityTransition)
        case .error:
            if let error = viewModel.errorMessage {
                Text(error)
                    .font(typography.supporting)
                    .foregroundStyle(theme.statusError)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .transition(AppMotion.opacityTransition)
            }
        case .result:
            VStack(alignment: .leading, spacing: DirectTranslationLayout.contentSpacing) {
                if showsOriginalTextSection {
                    originalTextSection
                        .zIndex(1)
                        .transition(AppMotion.opacityTransition)

                    Divider()
                }

                HUDMarkdownDocumentView(markdown: displayText)
                    .font(typography.body)
                    .transition(AppMotion.opacityTransition)
            }
        case .empty:
            Color.clear
                .frame(height: 0)
                .transition(AppMotion.opacityTransition)
        }
    }

    internal var displayText: String {
        viewModel.translatedText.isEmpty
            ? viewModel.streamingText
            : viewModel.translatedText
    }

    /// 번역이 완료되었고 원문이 존재하는지. 스트리밍 중에는 원문 토글과 섹션을 표시하지 않습니다.
    internal var canShowOriginalText: Bool {
        !viewModel.translatedText.isEmpty && !viewModel.sourceText.isEmpty
    }

    /// 원문 섹션 표시 여부. 기본은 접힘이며 사용자가 원문 보기 버튼을 누르면 펼쳐집니다.
    internal var showsOriginalTextSection: Bool {
        canShowOriginalText && viewModel.isOriginalTextExpanded
    }

    /// 원문 단어 조회 섹션. 단어를 클릭하면 별도 플로팅 창으로 뜻이 표시됩니다.
    private var originalTextSection: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            headerRow

            WordTokenizedView(
                text: viewModel.sourceText,
                savedWords: viewModel.vocabularyViewModel.savedWordTexts,
                selectedWord: viewModel.selectedWordForSave,
                onWordTap: onWordTap
            )
        }
    }

    private var headerRow: some View {
        HStack(spacing: 6) {
            Text(language.text(ko: "원문", en: "Original text"))
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)

            Button(action: speakOriginal) {
                Image(systemName: isPlayingOriginal ? "stop.fill" : "speaker.wave.2")
                    .font(typography.control)
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(isPlayingOriginal ? theme.brandPrimary : theme.textSecondary)
            .help(
                isPlayingOriginal
                    ? language.text(ko: "읽기 중지", en: "Stop speaking")
                    : language.text(ko: "원문 읽기", en: "Speak original text")
            )
            .accessibilityLabel(
                isPlayingOriginal
                    ? language.text(ko: "읽기 중지", en: "Stop speaking")
                    : language.text(ko: "원문 읽기", en: "Speak original text")
            )
        }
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
                HUDIconButton(
                    icon: "xmark.circle",
                    help: language.text(ko: "번역 취소", en: "Cancel translation"),
                    theme: theme
                ) {
                    viewModel.cancelRequest()
                }
                .transition(AppMotion.opacityTransition)
            }

            Spacer()

            if allowsPin {
                HUDIconButton(
                    icon: isPinned ? "pin.fill" : "pin",
                    help: isPinned
                        ? language.text(ko: "고정 해제", en: "Unpin")
                        : language.text(ko: "계속 열기", en: "Pin open"),
                    theme: theme,
                    isActive: isPinned
                ) {
                    isPinned.toggle()
                    onPinChange(isPinned)
                }
            }

            if showResultActions {
                Group {
                    if canShowOriginalText {
                        HUDIconButton(
                            icon: viewModel.isOriginalTextExpanded ? "doc.plaintext.fill" : "doc.plaintext",
                            help: viewModel.isOriginalTextExpanded
                                ? language.text(ko: "원문 숨기기", en: "Hide original text")
                                : language.text(ko: "원문 보기", en: "Show original text"),
                            theme: theme,
                            isActive: viewModel.isOriginalTextExpanded
                        ) {
                            toggleOriginalText()
                        }
                    }

                    HUDIconButton(
                        icon: "speaker.wave.2",
                        help: language.text(ko: "번역 읽기", en: "Speak translation"),
                        theme: theme
                    ) {
                        speakTranslation()
                    }

                    HUDIconButton(
                        icon: "doc.on.doc",
                        help: language.text(ko: "번역 복사", en: "Copy translation"),
                        theme: theme
                    ) {
                        viewModel.copyToClipboard()
                    }

                    HUDIconButton(
                        icon: "arrow.up.left.and.arrow.down.right",
                        help: language.text(ko: "메인 창에서 열기", en: "Open in main window"),
                        theme: theme
                    ) {
                        onExpand()
                    }
                }
                .transition(AppMotion.opacityTransition)
            }

            HUDIconButton(
                icon: "xmark",
                help: language.text(ko: "닫기", en: "Close"),
                theme: theme
            ) {
                onDismiss()
            }
        }
    }

    // MARK: - Background

    private var hudSurfaceShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: GlassRadius.medium, style: .continuous)
    }

    private var hudBackground: some View {
        VisualEffectView(
            material: .popover,
            blendingMode: .behindWindow
        )
        .clipShape(hudSurfaceShape)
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
        let plainText = HUDMarkdownDocument(markdown: text).plainText
        guard !plainText.isEmpty else { return }
        TTSService.shared.speak(text: plainText, languageCode: viewModel.lastResolvedTargetLanguage)
    }

    private var isPlayingOriginal: Bool {
        TTSService.shared.isSpeaking && TTSService.shared.currentText == viewModel.sourceText
    }

    private func toggleOriginalText() {
        let shouldExpand = !viewModel.isOriginalTextExpanded
        if !shouldExpand && isPlayingOriginal {
            TTSService.shared.stop()
        }
        if reduceMotion {
            viewModel.setOriginalTextExpanded(shouldExpand)
        } else {
            withAnimation(AppMotion.stateChangeAnimation) {
                viewModel.setOriginalTextExpanded(shouldExpand)
            }
        }
        onOriginalTextVisibilityChange(shouldExpand)
    }

    private func speakOriginal() {
        guard !viewModel.sourceText.isEmpty else { return }
        if isPlayingOriginal {
            TTSService.shared.stop()
        } else {
            TTSService.shared.speak(
                text: viewModel.sourceText,
                languageCode: viewModel.lastResolvedSourceLanguage
            )
        }
    }
}

// MARK: - HUD Icon Button

private struct HUDIconButton: View {
    let icon: String
    let help: String
    let theme: AnyThemeColors
    var isActive: Bool = false
    var action: () -> Void = {}

    @Environment(\.typography) private var typography
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    private var buttonShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: GlassRadius.small, style: .continuous)
    }

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(typography.control)
                .foregroundStyle(iconColor)
                .frame(
                    width: DirectTranslationLayout.actionSize,
                    height: DirectTranslationLayout.actionSize
                )
                .background(backgroundColor, in: buttonShape)
                .overlay(
                    buttonShape
                        .stroke(isActive ? theme.primaryColor : theme.borderColor, lineWidth: 1)
                )
                .contentShape(buttonShape)
        }
        .buttonStyle(.plain)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isHovered)
        .animation(reduceMotion ? nil : AppMotion.feedbackAnimation, value: isActive)
        .help(help)
        .accessibilityLabel(help)
        .onHover { isHovered = $0 }
    }

    private var iconColor: Color {
        if isActive {
            return theme.brandPrimary
        }
        return isHovered ? theme.textPrimary : theme.textSecondary
    }

    private var backgroundColor: Color {
        if isActive {
            return theme.brandPrimaryMuted
        }
        return isHovered ? theme.hoverOverlay : theme.buttonSecondaryBackground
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
