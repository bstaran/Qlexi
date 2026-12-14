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
        .floatingSurface()
    }

    // MARK: - Content Views

    private var ocrLanguageControls: some View {
        let currentPreset = viewModel.captureContext?.recognitionPreset ?? OCRRecognitionPreset.default
        let currentTargetLabel = LanguageConstants.targetOptions
            .first { $0.id == viewModel.lastResolvedTargetLanguage }?
            .label(in: language) ?? viewModel.lastResolvedTargetLanguage

        return VStack(alignment: .leading, spacing: AppSpacing.small) {
            ocrLanguagePickerRow(title: language.text(ko: "인식 언어", en: "Recognition Language")) {
                MenuPicker(
                    title: language.text(ko: "인식 언어", en: "Recognition Language"),
                    selection: Binding(
                        get: { currentPreset },
                        set: { viewModel.updateOCRRecognitionPreset($0) }
                    ),
                    selectedLabel: currentPreset.displayName(in: language)
                ) {
                    ForEach(OCRRecognitionPreset.allCases) { preset in
                        Text(preset.displayName(in: language)).tag(preset)
                    }
                }
            }

            ocrLanguagePickerRow(title: language.text(ko: "번역 언어", en: "Translation Target")) {
                MenuPicker(
                    title: language.text(ko: "번역 언어", en: "Translation Target"),
                    selection: Binding(
                        get: { viewModel.lastResolvedTargetLanguage },
                        set: { viewModel.updateOCRTargetLanguage($0) }
                    ),
                    selectedLabel: currentTargetLabel
                ) {
                    ForEach(LanguageConstants.targetOptions) { option in
                        Text(option.label(in: language)).tag(option.id)
                    }
                }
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
            InlineStatus.progress(language.text(ko: "번역 중...", en: "Translating..."))
                .frame(maxWidth: .infinity, alignment: .leading)
        case .error:
            if let error = viewModel.errorMessage {
                InlineStatus.error(error)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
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
        SectionHeader(language.text(ko: "원문", en: "Original text"), size: .caption) {
            IconButton(
                isPlayingOriginal ? "stop.fill" : "speaker.wave.2",
                help: isPlayingOriginal
                    ? language.text(ko: "읽기 중지", en: "Stop speaking")
                    : language.text(ko: "원문 읽기", en: "Speak original text"),
                isOn: isPlayingOriginal,
                action: speakOriginal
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
        HStack(spacing: AppSpacing.xxSmall) {
            IconButtonGroup {
                if viewModel.isLoading {
                    IconButton(
                        "xmark.circle",
                        help: language.text(ko: "번역 취소", en: "Cancel translation")
                    ) {
                        viewModel.cancelRequest()
                    }
                    .transition(AppMotion.opacityTransition)
                }

                if allowsPin {
                    IconButton(
                        isPinned ? "pin.fill" : "pin",
                        help: isPinned
                            ? language.text(ko: "고정 해제", en: "Unpin")
                            : language.text(ko: "계속 열기", en: "Pin open"),
                        isOn: isPinned
                    ) {
                        isPinned.toggle()
                        onPinChange(isPinned)
                    }
                }

                if showResultActions {
                    Group {
                        if canShowOriginalText {
                            IconButton(
                                viewModel.isOriginalTextExpanded ? "doc.plaintext.fill" : "doc.plaintext",
                                help: viewModel.isOriginalTextExpanded
                                    ? language.text(ko: "원문 숨기기", en: "Hide original text")
                                    : language.text(ko: "원문 보기", en: "Show original text"),
                                isOn: viewModel.isOriginalTextExpanded
                            ) {
                                toggleOriginalText()
                            }
                        }

                        IconButton(
                            "speaker.wave.2",
                            help: language.text(ko: "번역 읽기", en: "Speak translation")
                        ) {
                            speakTranslation()
                        }

                        IconButton(
                            "doc.on.doc",
                            help: language.text(ko: "번역 복사", en: "Copy translation")
                        ) {
                            viewModel.copyToClipboard()
                        }

                        IconButton(
                            "arrow.up.left.and.arrow.down.right",
                            help: language.text(ko: "메인 창에서 열기", en: "Open in main window")
                        ) {
                            onExpand()
                        }
                    }
                    .transition(AppMotion.opacityTransition)
                }
            }

            Spacer(minLength: 0)

            IconButton(
                "xmark",
                help: language.text(ko: "닫기", en: "Close")
            ) {
                onDismiss()
            }
        }
        .padding(.horizontal, -AppSpacing.xSmall)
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
