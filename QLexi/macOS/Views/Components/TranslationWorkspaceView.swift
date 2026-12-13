import SwiftUI

/// Translation Session content for the main window content slot.
struct TranslationWorkspaceView: View {
    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Bindable var workspace: TranslationSessionWorkspace
    var vocabularyViewModel: VocabularyViewModel
    var onOpenVocabulary: (String) -> Void
    var onTranslated: (() -> Void)? = nil

    @AppStorage("sourceLanguage") private var sourceLanguage = "auto"
    @AppStorage("targetLanguage") private var targetLanguage = "en"

    var body: some View {
        VStack(spacing: 0) {
            TranslationHeaderView(
                sourceLanguage: $sourceLanguage,
                targetLanguage: $targetLanguage,
                isInsightsPresented: $workspace.isInsightsPresented,
                headerHeight: MainPopoverView.Layout.workspaceHeaderHeight
            )

            ContentStage {
                HStack(spacing: 0) {
                    translationCanvas
                        .frame(
                            minWidth: MainPopoverView.Layout.translationWorkspaceMinWidth,
                            maxWidth: .infinity
                        )

                    if workspace.isInsightsPresented {
                        Divider()
                            .frame(width: MainPopoverView.Layout.splitDividerWidth)

                        InsightsPaneView(viewModel: workspace.viewModel)
                            .frame(
                                minWidth: MainPopoverView.Layout.insightsPaneMinWidth,
                                idealWidth: MainPopoverView.Layout.insightsPaneIdealWidth,
                                maxWidth: MainPopoverView.Layout.insightsPaneMaxWidth
                            )
                    }
                }
            }
        }
        .onAppear {
            normalizeLanguageSelection()
            workspace.viewModel.refreshAIService()
        }
    }

    // MARK: - Canvas

    private var translationCanvas: some View {
        VStack(spacing: 0) {
            if let feedback = workspace.sessionRestoreFeedback {
                Text(feedback)
                    .font(typography.metadata)
                    .foregroundStyle(theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, AppSpacing.large)
                    .padding(.vertical, AppSpacing.xSmall)
                    .liquidGlassPanel(
                        cornerRadius: GlassRadius.small,
                        fallbackFill: theme.hoverOverlay,
                        showsShadow: false
                    )
                    .accessibilityLabel(feedback)
            }

            VStack(spacing: 0) {
                HSplitView {
                    InputPaneView(
                        inputText: $workspace.inputText,
                        hasMessages: !workspace.viewModel.messages.isEmpty
                    ) {
                        workspace.clearConversation()
                    }
                    .frame(minWidth: MainPopoverView.Layout.inputPaneMinWidth)

                    OutputPaneView(
                        viewModel: workspace.viewModel,
                        vocabularyViewModel: vocabularyViewModel,
                        selectedWordForSave: $workspace.selectedWordForSave,
                        selectedWordMeaning: $workspace.selectedWordMeaning,
                        isLookingUpWord: $workspace.isLookingUpWord,
                        addedWordFeedback: $workspace.addedWordFeedback,
                        isAddingWord: $workspace.isAddingWord,
                        onOpenVocabulary: onOpenVocabulary,
                        sourceLanguage: sourceLanguage,
                        targetLanguage: targetLanguage
                    )
                    .frame(minWidth: MainPopoverView.Layout.outputPaneMinWidth)
                }

                Divider()

                TranslationFooterView(
                    inputText: workspace.inputText,
                    isLoading: workspace.viewModel.isLoading,
                    isStreaming: workspace.viewModel.isStreaming,
                    onTranslate: {
                        workspace.translate()
                        onTranslated?()
                    }
                ) {
                    workspace.viewModel.cancelRequest()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Helpers

    private func normalizeLanguageSelection() {
        if !LanguageConstants.sourceOptions.map(\.id).contains(sourceLanguage) {
            sourceLanguage = "auto"
        }
        if !LanguageConstants.targetOptions.map(\.id).contains(targetLanguage) {
            targetLanguage = "en"
        }
    }
}
