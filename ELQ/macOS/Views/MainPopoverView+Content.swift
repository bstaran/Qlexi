//
//  MainPopoverView+Content.swift
//  ELQ
//

import SwiftUI

// MARK: - Content Views

extension MainPopoverView {
    // MARK: - Main Content Area

    @ViewBuilder
    var mainContentArea: some View {
        switch selectedTab {
        case .translate:
            translationContent
        case .history:
            historyContent
        case .vocabulary:
            vocabularyContent
        }
    }

    // MARK: - Translation Content

    var translationContent: some View {
        HStack(spacing: 0) {
            translationWorkspace
                .frame(
                    minWidth: Layout.translationWorkspaceMinWidth,
                    maxWidth: .infinity
                )

            if isInsightsPresented {
                Divider()
                    .frame(width: Layout.splitDividerWidth)

                InsightsPaneView(viewModel: viewModel)
                    .frame(
                        minWidth: Layout.insightsPaneMinWidth,
                        idealWidth: Layout.insightsPaneIdealWidth,
                        maxWidth: Layout.insightsPaneMaxWidth
                    )
            }
        }
    }

    private var translationWorkspace: some View {
        VStack(spacing: 0) {
            TranslationHeaderView(
                sourceLanguage: $sourceLanguage,
                targetLanguage: $targetLanguage,
                isInsightsPresented: $isInsightsPresented,
                headerHeight: Layout.workspaceHeaderHeight
            )

            VStack(spacing: 0) {
                HSplitView {
                    InputPaneView(
                        inputText: $inputText,
                        hasMessages: !viewModel.messages.isEmpty
                    ) {
                        viewModel.clearHistory()
                        inputText = ""
                    }
                    .frame(minWidth: Layout.inputPaneMinWidth)

                    OutputPaneView(
                        viewModel: viewModel,
                        vocabularyViewModel: vocabularyViewModel,
                        selectedWordForSave: $selectedWordForSave,
                        selectedWordMeaning: $selectedWordMeaning,
                        isLookingUpWord: $isLookingUpWord,
                        addedWordFeedback: $addedWordFeedback,
                        isAddingWord: $isAddingWord,
                        selectedTab: $selectedTab,
                        sourceLanguage: sourceLanguage,
                        targetLanguage: targetLanguage
                    )
                    .frame(minWidth: Layout.outputPaneMinWidth)
                }

                Divider()

                TranslationFooterView(
                    inputText: inputText,
                    isLoading: viewModel.isLoading,
                    isStreaming: viewModel.isStreaming,
                    onTranslate: translateAction
                ) {
                    viewModel.cancelRequest()
                }
            }
            .background(theme.windowBackground)
        }
    }

    // MARK: - History Content

    var historyContent: some View {
        ZStack(alignment: .topLeading) {
            VisualEffectView(material: .contentBackground, blendingMode: .behindWindow)
            HistoryPanelView(
                historyViewModel: historyViewModel,
                onSelectSession: selectSessionAction
            )
        }
    }

    // MARK: - Vocabulary Content

    var vocabularyContent: some View {
        ZStack(alignment: .topLeading) {
            VisualEffectView(material: .contentBackground, blendingMode: .behindWindow)
            VocabularyPanelView(vocabularyViewModel: vocabularyViewModel)
        }
    }

    // MARK: - Border

    var windowBorder: some View {
        RoundedRectangle(cornerRadius: 0)
            .stroke(theme.borderColor, lineWidth: 1)
            .allowsHitTesting(false)
    }
}
