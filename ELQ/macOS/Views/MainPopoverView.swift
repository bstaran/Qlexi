//
//  MainPopoverView.swift
//  ELQ
//
//  Created by BongChun An on 1/18/26.
//

import AppKit
import SwiftUI

/// Thin main-window shell: sidebar + content slot driven by MainWindowCoordinator.
struct MainPopoverView: View {
    @Environment(\.theme) var theme
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @State var coordinator: MainWindowCoordinator
    @State var translationWorkspace = TranslationSessionWorkspace()
    @State var historyViewModel = HistoryViewModel()
    /// AppDelegate가 소유한 공유 단어장 ViewModel (HUD와 목록을 공유)
    var vocabularyViewModel: VocabularyViewModel

    // MARK: - Layout Constants

    enum Layout {
        static let sidebarWidth = SidebarPresentation.expanded.width
        static let workspaceHeaderHeight: CGFloat = 48
        static let inputPaneMinWidth: CGFloat = 220
        static let outputPaneMinWidth: CGFloat = 240
        static let translationWorkspaceMinWidth: CGFloat = 480
        static let splitDividerWidth: CGFloat = 1
        static let nativeSplitDividerAllowance: CGFloat = 10
        static let insightsPaneMinWidth: CGFloat = 240
        static let insightsPaneIdealWidth: CGFloat = 280
        static let insightsPaneMaxWidth: CGFloat = 360
        static let sidebarToggleButtonSize: CGFloat = 32
        static let sidebarToggleTrafficLightSpacing = AppSpacing.large
        static let sidebarContentTopPadding = AppSpacing.large
        static let windowMinWidth: CGFloat = 970
        static let windowMinHeight: CGFloat = 620
    }

    // MARK: - Initialization

    init(
        coordinator: MainWindowCoordinator = MainWindowCoordinator(),
        vocabularyViewModel: VocabularyViewModel
    ) {
        _coordinator = State(initialValue: coordinator)
        self.vocabularyViewModel = vocabularyViewModel
    }

    // MARK: - Body

    var body: some View {
        @Bindable var coordinator = coordinator

        ZStack(alignment: .topLeading) {
            HStack(spacing: 0) {
                sidebarColumn
                    .frame(width: coordinator.sidebarPresentation.width)
                    .animation(
                        AppMotion.sidebarAnimation(reduceMotion: accessibilityReduceMotion),
                        value: coordinator.sidebarPresentation
                    )

                VStack(spacing: 0) {
                    mainContentArea
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .frame(minWidth: Layout.windowMinWidth, minHeight: Layout.windowMinHeight)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .background(theme.windowBackground)
        .overlay(windowBorder)
        .onExitCommand {
            NSApplication.shared.keyWindow?.close()
        }
        .onAppear {
            Task {
                await vocabularyViewModel.loadWords()
            }
            if translationWorkspace.consumePendingTranslate(from: coordinator) {
                refreshHistoryAfterDelay()
            }
        }
        .onChange(of: coordinator.pendingTranslationRevision) { _, _ in
            if translationWorkspace.consumePendingTranslate(from: coordinator) {
                refreshHistoryAfterDelay()
            }
        }
    }

    // MARK: - Actions

    func selectSessionAction(_ session: TranslationSession) {
        translationWorkspace.loadSession(session)
        translationWorkspace.sessionRestoreFeedback = "기록을 불러왔습니다"
        coordinator.selectTab(.translate)
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            if translationWorkspace.sessionRestoreFeedback == "기록을 불러왔습니다" {
                translationWorkspace.sessionRestoreFeedback = nil
            }
        }
    }

    func openVocabularyTab(searchWord: String) {
        vocabularyViewModel.searchText = searchWord
        coordinator.selectTab(.vocabulary)
    }

    func openTranslateTab() {
        coordinator.selectTab(.translate)
    }

    func retranslateSentence(_ sentence: String) {
        coordinator.openTranslate(text: sentence)
    }

    func refreshHistoryAfterDelay() {
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            await historyViewModel.loadSessions()
        }
    }
}

#Preview("Dark") {
    MainPopoverView(vocabularyViewModel: VocabularyViewModel())
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    MainPopoverView(vocabularyViewModel: VocabularyViewModel())
        .withTheme()
        .preferredColorScheme(.light)
}
