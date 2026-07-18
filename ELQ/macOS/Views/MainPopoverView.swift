//
//  MainPopoverView.swift
//  ELQ
//
//  Created by BongChun An on 1/18/26.
//

import AppKit
import SwiftUI

struct MainPopoverView: View {
    @Environment(\.theme) var theme
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion
    @State var viewModel = ChatViewModel()
    @State var inputText: String = ""
    @State var coordinator: MainWindowCoordinator
    @State var selectedTab: NavigationTab = .translate
    @State var historyViewModel = HistoryViewModel()
    @State var vocabularyViewModel = VocabularyViewModel()
    @State var isAddingWord = false
    @State var addedWordFeedback: String?
    @State var selectedWordForSave: String?
    @State var selectedWordMeaning: WordMeaningInfo?
    @State var isLookingUpWord = false
    @State var isInsightsPresented = false
    @AppStorage("sourceLanguage") var sourceLanguage = "auto"
    @AppStorage("targetLanguage") var targetLanguage = "en"

    // MARK: - Layout Constants

    enum Layout {
        static let sidebarWidth = SidebarPresentation.expanded.width
        static let workspaceHeaderHeight: CGFloat = 52
        static let inputPaneMinWidth: CGFloat = 230
        static let outputPaneMinWidth: CGFloat = 260
        static let translationWorkspaceMinWidth: CGFloat = 500
        static let splitDividerWidth: CGFloat = 1
        static let nativeSplitDividerAllowance: CGFloat = 10
        static let insightsPaneMinWidth: CGFloat = 240
        static let insightsPaneIdealWidth: CGFloat = 280
        static let insightsPaneMaxWidth: CGFloat = 360
        static let sidebarToggleButtonSize: CGFloat = 32
        static let sidebarToggleTrafficLightSpacing: CGFloat = 16
        static let sidebarContentTopPadding: CGFloat = 16
        static let windowMinWidth: CGFloat = 970
        static let windowMinHeight: CGFloat = 620
    }

    // MARK: - Initialization

    init(coordinator: MainWindowCoordinator = MainWindowCoordinator()) {
        _coordinator = State(initialValue: coordinator)
    }

    // MARK: - Body

    var body: some View {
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
            viewModel.refreshAIService()
            normalizeLanguageSelection()
            Task {
                await vocabularyViewModel.loadWords()
            }
            handlePendingActionIfNeeded()
        }
        .onChange(of: coordinator.pendingAction) { _, _ in
            handlePendingActionIfNeeded()
        }
    }

    // MARK: - Actions

    func translateAction() {
        selectedWordForSave = nil
        selectedWordMeaning = nil
        isLookingUpWord = false
        viewModel.translate(text: inputText)
        refreshHistoryAfterDelay()
    }

    func selectSessionAction(_ session: TranslationSession) {
        selectedWordForSave = nil
        selectedWordMeaning = nil
        isLookingUpWord = false
        viewModel.loadSession(session)
        inputText = viewModel.lastOriginalText ?? ""
        selectedTab = .translate
    }

    private func normalizeLanguageSelection() {
        if !LanguageConstants.sourceOptions.map(\.id).contains(sourceLanguage) {
            sourceLanguage = "auto"
        }

        if !LanguageConstants.targetOptions.map(\.id).contains(targetLanguage) {
            targetLanguage = "en"
        }
    }

    private func handlePendingActionIfNeeded() {
        guard let action = coordinator.consumePendingAction() else { return }

        switch action {
        case .translate(let text):
            guard !text.isEmpty else { return }
            selectedTab = .translate
            inputText = text
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                translateAction()
            }
        case .switchTab(let tab):
            selectedTab = tab
        }
    }

    private func refreshHistoryAfterDelay() {
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            await historyViewModel.loadSessions()
        }
    }
}

#Preview("Dark") {
    MainPopoverView()
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    MainPopoverView()
        .withTheme()
        .preferredColorScheme(.light)
}
