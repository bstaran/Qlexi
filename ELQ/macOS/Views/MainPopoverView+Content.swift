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
        switch coordinator.selectedTab {
        case .translate:
            translationContent
        case .history:
            historyContent
        case .vocabulary:
            vocabularyContent
        case .settings:
            settingsContent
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
        .background(theme.windowBackground)
    }

    // MARK: - Vocabulary Content

    var vocabularyContent: some View {
        VocabularyPanelView(
            vocabularyViewModel: vocabularyViewModel,
            onGoToTranslate: openTranslateTab,
            onRetranslate: retranslateSentence
        )
        .background(theme.windowBackground)
    }

    // MARK: - Settings Content

    var settingsContent: some View {
        @Bindable var coordinator = coordinator
        return SettingsWorkspace(selectedCategory: $coordinator.selectedSettingsCategory)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(theme.windowBackground)
    }

    // MARK: - Border

    var windowBorder: some View {
        RoundedRectangle(cornerRadius: 0)
            .stroke(theme.borderColor, lineWidth: 1)
            .allowsHitTesting(false)
    }
}
