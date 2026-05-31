//
//  MainPopoverView.swift
//  ELQ
//
//  Created by BongChun An on 1/18/26.
//

import SwiftUI

struct MainPopoverView: View {
    @Environment(\.theme) var theme
    @State var viewModel = ChatViewModel()
    @State var inputText: String = ""
    @State var coordinator: MainWindowCoordinator
    @State var selectedTab: NavigationTab = .translate
    @State var settingsTab: SettingsView.Tabs = .general
    @State var historyViewModel = HistoryViewModel()
    @State var vocabularyViewModel = VocabularyViewModel()
    @State var isAddingWord = false
    @State var addedWordFeedback: String?
    @State var selectedWordForSave: String?
    @State var selectedWordMeaning: WordMeaningInfo?
    @State var isLookingUpWord = false
    @AppStorage("sourceLanguage") var sourceLanguage = "auto"
    @AppStorage("targetLanguage") var targetLanguage = "en"

    // MARK: - Layout Constants

    enum Layout {
        static let iconBarWidth: CGFloat = 72
        static let secondarySidebarWidth: CGFloat = 300
        static let settingsSidebarWidth: CGFloat = 256
        static let mainContentMinWidth: CGFloat = 600
        static let titleBarHeight: CGFloat = 52
        static let inputPaneMinWidth: CGFloat = 200
        static let outputPaneMinWidth: CGFloat = 200
        static let insightsPaneWidth: CGFloat = 220
        static let windowMinWidth: CGFloat = iconBarWidth + mainContentMinWidth
        static let windowMinHeight: CGFloat = 500
    }

    // MARK: - Initialization

    init(coordinator: MainWindowCoordinator = MainWindowCoordinator()) {
        _coordinator = State(initialValue: coordinator)
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            GlowBackgroundView()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                windowTitleBar

                HStack(spacing: 0) {
                    IconNavigationBar(selectedTab: $selectedTab)
                        .overlay(alignment: .trailing) {
                            Rectangle()
                                .fill(theme.dividerColor)
                                .frame(width: 1)
                        }

                    secondarySidebar

                    mainContentArea
                }
            }
        }
        .frame(minWidth: Layout.windowMinWidth, minHeight: Layout.windowMinHeight)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .darkGlassBackground(ignoresSafeArea: true)
        .overlay(borderOverlays)
        .animation(.easeInOut(duration: 0.3), value: selectedTab)
        .onExitCommand {
            NSApplication.shared.keyWindow?.close()
        }
        .onAppear {
            viewModel.refreshAIService()
            normalizeLanguageSelection()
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
    }

    func selectSessionAction(_ session: TranslationSession) {
        selectedWordForSave = nil
        selectedWordMeaning = nil
        isLookingUpWord = false
        viewModel.loadSession(session)
        inputText = viewModel.lastOriginalText ?? ""
    }

    func swapLanguages() {
        guard sourceLanguage != "auto" else { return }
        let temp = sourceLanguage
        sourceLanguage = targetLanguage
        targetLanguage = temp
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
