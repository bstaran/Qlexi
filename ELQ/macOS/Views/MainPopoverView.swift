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
    @State private var isSidebarOpen = false
    @State private var sidebarTab: SidebarTab = .history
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
        static let historyPanelWidth: CGFloat = 400
        static let mainContentMinWidth: CGFloat = 740
        static let inlineHistoryMinWidth: CGFloat = historyPanelWidth + mainContentMinWidth
        static let headerHeight: CGFloat = 36
        static let headerSpacing: CGFloat = 16
        static let inputPaneMinWidth: CGFloat = 200
        static let outputPaneMinWidth: CGFloat = 200
        static let insightsPaneWidth: CGFloat = 220
        static let windowMinWidth: CGFloat = historyPanelWidth + 800 + 1
        static let windowMinHeight: CGFloat = 500
    }

    // MARK: - Initialization

    init(coordinator: MainWindowCoordinator = MainWindowCoordinator()) {
        _coordinator = State(initialValue: coordinator)
    }

    // MARK: - Body

    var body: some View {
        GeometryReader { proxy in
            let showsInlineHistory = proxy.size.width >= Layout.inlineHistoryMinWidth

            ZStack {
                GlowBackgroundView()

                VStack(spacing: 0) {
                    TranslationHeaderView(
                        sourceLanguage: $sourceLanguage,
                        targetLanguage: $targetLanguage,
                        isSidebarOpen: $isSidebarOpen,
                        trafficLightEndX: coordinator.trafficLightEndX,
                        trafficLightMidY: coordinator.trafficLightMidY,
                        headerHeight: Layout.headerHeight,
                        headerSpacing: Layout.headerSpacing,
                        onOpenSettings: openSettings
                    )

                    Rectangle()
                        .fill(theme.borderColor)
                        .frame(height: 1)

                    contentLayout(showsInlineHistory: showsInlineHistory)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeInOut(duration: 0.3), value: isSidebarOpen)
        }
        .frame(minWidth: Layout.windowMinWidth, minHeight: Layout.windowMinHeight)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .darkGlassBackground()
        .ignoresSafeArea()
        .overlay(borderOverlays)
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

    // MARK: - Content Layout

    @ViewBuilder
    private func contentLayout(showsInlineHistory: Bool) -> some View {
        if showsInlineHistory {
            HStack(spacing: 0) {
                if isSidebarOpen {
                    sidebarPanel
                        .transition(.move(edge: .leading))

                    Rectangle()
                        .fill(theme.dividerColor)
                        .frame(width: 1)
                }

                mainContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        } else {
            HStack(spacing: 0) {
                if isSidebarOpen {
                    sidebarPanel
                        .transition(.move(edge: .leading))

                    Rectangle()
                        .fill(theme.dividerColor)
                        .frame(width: 1)
                }

                mainContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay(
                        Group {
                            if isSidebarOpen {
                                Color.black.opacity(0.001)
                                    .onTapGesture {
                                        isSidebarOpen = false
                                    }
                            }
                        }
                    )
            }
        }
    }

    // MARK: - Sidebar Panel

    private var sidebarPanel: some View {
        SidebarPanelView(
            isPresented: $isSidebarOpen,
            selectedTab: $sidebarTab,
            historyViewModel: historyViewModel,
            vocabularyViewModel: vocabularyViewModel,
            onSelectSession: { session in
                selectedWordForSave = nil
                selectedWordMeaning = nil
                isLookingUpWord = false
                viewModel.loadSession(session)
                inputText = viewModel.lastOriginalText ?? ""
            }
        )
        .frame(width: Layout.historyPanelWidth)
    }

    // MARK: - Main Content

    private var mainContent: some View {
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
                    sidebarTab: $sidebarTab,
                    isSidebarOpen: $isSidebarOpen,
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
                isSidebarOpen: $isSidebarOpen,
                sidebarTab: $sidebarTab,
                inputText: inputText,
                isLoading: viewModel.isLoading,
                isStreaming: viewModel.isStreaming,
                onTranslate: translateAction,
                onCancel: { viewModel.cancelRequest() }
            )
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
            .padding(.top, max(Layout.headerHeight, 2 * coordinator.trafficLightMidY) + 1)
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

    private func openSettings() {
        if let appDelegate = NSApp.delegate as? AppDelegate {
            appDelegate.openSettings()
        } else {
            NSApp.sendAction(#selector(AppDelegate.openSettings), to: nil, from: nil)
        }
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
            inputText = text
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                translateAction()
            }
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
