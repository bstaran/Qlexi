//
//  MainPopoverView.swift
//  ELQ
//
//  Created by BongChun An on 1/18/26.
//

import SwiftUI

struct MainPopoverView: View {
    @Environment(\.theme) private var theme
    @State private var viewModel = ChatViewModel()
    @State private var inputText: String = ""
    @State private var coordinator: MainWindowCoordinator
    @State private var selectedTab: NavigationTab = .translate
    @State private var settingsTab: SettingsView.Tabs = .general
    @State private var historyViewModel = HistoryViewModel()
    @State private var vocabularyViewModel = VocabularyViewModel()
    @State private var isAddingWord = false
    @State private var addedWordFeedback: String?
    @State private var selectedWordForSave: String?
    @State private var selectedWordMeaning: WordMeaningInfo?
    @State private var isLookingUpWord = false
    @AppStorage("sourceLanguage") private var sourceLanguage = "auto"
    @AppStorage("targetLanguage") private var targetLanguage = "en"

    // MARK: - Layout Constants

    private enum Layout {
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
        .darkGlassBackground()
        .ignoresSafeArea()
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

    // MARK: - Window Title Bar

    @ViewBuilder
    private var windowTitleBar: some View {
        ZStack {
            switch selectedTab {
            case .translate, .history, .vocabulary:
                HStack(spacing: 16) {
                    LanguageMenuButton(
                        options: LanguageConstants.sourceOptions,
                        selection: $sourceLanguage,
                        isPrimary: false
                    )

                    Button(action: swapLanguages) {
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.system(size: 12))
                            .foregroundColor(theme.textTertiary)
                            .frame(width: 24, height: 24)
                            .background(theme.buttonSecondaryBackground.opacity(0.5))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .help("Swap languages")

                    LanguageMenuButton(
                        options: LanguageConstants.targetOptions,
                        selection: $targetLanguage,
                        isPrimary: true
                    )
                }

            case .settings:
                Text("ELQ \u{2014} Settings")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(theme.textSecondary.opacity(0.6))
            }
        }
        .frame(height: Layout.titleBarHeight)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.03))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(theme.dividerColor)
                .frame(height: 1)
        }
    }

    // MARK: - Secondary Sidebar

    @ViewBuilder
    private var secondarySidebar: some View {
        switch selectedTab {
        case .translate:
            EmptyView()
        case .history:
            historySidebar
        case .vocabulary:
            vocabularySidebar
        case .settings:
            settingsSidebar
        }
    }

    private var historySidebar: some View {
        HStack(spacing: 0) {
            HistoryPanelView(
                historyViewModel: historyViewModel,
                onSelectSession: selectSessionAction
            )
            .frame(width: Layout.secondarySidebarWidth)

            Rectangle()
                .fill(theme.dividerColor)
                .frame(width: 1)
        }
    }

    private var vocabularySidebar: some View {
        HStack(spacing: 0) {
            VocabularyPanelView(vocabularyViewModel: vocabularyViewModel)
                .frame(width: Layout.secondarySidebarWidth)

            Rectangle()
                .fill(theme.dividerColor)
                .frame(width: 1)
        }
    }

    private var settingsSidebar: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("APPLICATION")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(theme.textPlaceholder)
                    .tracking(1.5)
                    .padding(.horizontal, 12)
                    .padding(.top, 16)
                    .padding(.bottom, 8)

                ForEach(SettingsView.Tabs.allCases, id: \.self) { tab in
                    SidebarMenuItem(
                        icon: tab.icon,
                        title: tab.title,
                        isSelected: settingsTab == tab
                    ) {
                        settingsTab = tab
                    }
                }

                Spacer()

                VStack(alignment: .leading, spacing: 4) {
                    Text("ELQ")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(theme.primaryColor)
                    Text("AI-Powered Translator")
                        .font(.system(size: 12))
                        .foregroundColor(theme.textSecondary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
            }
            .frame(width: Layout.settingsSidebarWidth)
            .background(theme.buttonSecondaryBackground.opacity(0.2))

            Rectangle()
                .fill(theme.dividerColor)
                .frame(width: 1)
        }
    }

    // MARK: - Main Content Area

    @ViewBuilder
    private var mainContentArea: some View {
        switch selectedTab {
        case .translate, .history, .vocabulary:
            translationContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .settings:
            settingsContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: - Translation Content

    private var translationContent: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                InputPaneView(
                    inputText: $inputText,
                    hasMessages: !viewModel.messages.isEmpty,
                    onClear: {
                        viewModel.clearHistory()
                        inputText = ""
                    }
                )
                .frame(minWidth: Layout.inputPaneMinWidth, maxWidth: .infinity, maxHeight: .infinity)
                .clipped()

                Rectangle()
                    .fill(theme.dividerColor)
                    .frame(width: 1)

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
                .frame(minWidth: Layout.outputPaneMinWidth, maxWidth: .infinity, maxHeight: .infinity)
                .clipped()

                Rectangle()
                    .fill(theme.dividerColor)
                    .frame(width: 1)

                InsightsPaneView(viewModel: viewModel)
                    .frame(width: Layout.insightsPaneWidth)
                    .clipped()
            }

            Rectangle()
                .fill(theme.dividerColor)
                .frame(height: 1)

            TranslationFooterView(
                inputText: inputText,
                isLoading: viewModel.isLoading,
                isStreaming: viewModel.isStreaming,
                onTranslate: translateAction,
                onCancel: { viewModel.cancelRequest() }
            )
        }
    }

    // MARK: - Settings Content

    private var settingsContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                settingsContentHeader

                switch settingsTab {
                case .general:
                    GeneralSettingsView(navigateToShortcuts: {
                        settingsTab = .shortcuts
                    })
                case .shortcuts:
                    ShortcutsSettingsView()
                case .api:
                    APISettingsView()
                case .appearance:
                    AppearanceSettingsView()
                }
            }
            .padding(40)
        }
    }

    private var settingsContentHeader: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(settingsTab.title)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(theme.textPrimary)

            Text(settingsHeaderDescription)
                .font(.system(size: 14))
                .foregroundColor(theme.textPlaceholder)
        }
    }

    private var settingsHeaderDescription: String {
        switch settingsTab {
        case .general: return "Configure general application settings."
        case .shortcuts: return "Configure keyboard shortcuts for quick access."
        case .api: return "Manage API providers and keys."
        case .appearance: return "Customize the look and feel."
        }
    }

    // MARK: - Border Overlays

    private var borderOverlays: some View {
        Group {
            VStack(spacing: 0) {
                Spacer()
                Rectangle()
                    .fill(theme.borderColor)
                    .frame(height: 1)
            }
            .ignoresSafeArea()

            HStack(spacing: 0) {
                Rectangle()
                    .fill(theme.borderColor)
                    .frame(width: 1)
                Spacer()
                Rectangle()
                    .fill(theme.borderColor)
                    .frame(width: 1)
            }
            .padding(.top, Layout.titleBarHeight)
            .ignoresSafeArea()
        }
    }

    // MARK: - Actions

    private func translateAction() {
        selectedWordForSave = nil
        selectedWordMeaning = nil
        isLookingUpWord = false
        viewModel.translate(text: inputText)
    }

    private func selectSessionAction(_ session: TranslationSession) {
        selectedWordForSave = nil
        selectedWordMeaning = nil
        isLookingUpWord = false
        viewModel.loadSession(session)
        inputText = viewModel.lastOriginalText ?? ""
    }

    private func swapLanguages() {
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
