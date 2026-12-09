//
//  MainPopoverView+Content.swift
//  QLexi
//

import SwiftUI

// MARK: - Content Views

extension MainPopoverView {
    // MARK: - Main Content Area

    @ViewBuilder
    var mainContentArea: some View {
        switch coordinator.selectedTab {
        case .translate, .settings:
            translationContent
        case .history:
            historyContent
        case .vocabulary:
            vocabularyContent
        }
    }

    // MARK: - Translation Content

    var translationContent: some View {
        TranslationWorkspaceView(
            workspace: translationWorkspace,
            vocabularyViewModel: vocabularyViewModel,
            onOpenVocabulary: { word in
                openVocabularyTab(searchWord: word)
            },
            onTranslated: refreshHistoryAfterDelay
        )
    }

    // MARK: - History Content

    var historyContent: some View {
        HistoryPanelView(
            historyViewModel: historyViewModel,
            onSelectSession: selectSessionAction
        )
    }

    // MARK: - Vocabulary Content

    var vocabularyContent: some View {
        VocabularyPanelView(
            vocabularyViewModel: vocabularyViewModel,
            onGoToTranslate: openTranslateTab,
            onRetranslate: retranslateSentence
        )
    }
}
