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
    @State private var isHoveringOutput = false
    @State private var vocabularyViewModel = VocabularyViewModel()
    @State private var isAddingWord = false
    @State private var addedWordFeedback: String?
    @State private var selectedWordForSave: String?
    @State private var selectedWordMeaning: WordMeaningInfo?
    @State private var isLookingUpWord = false
    @AppStorage("sourceLanguage") private var sourceLanguage = "auto"
    @AppStorage("targetLanguage") private var targetLanguage = "en"

    init(coordinator: MainWindowCoordinator = MainWindowCoordinator()) {
        _coordinator = State(initialValue: coordinator)
    }

    private struct LanguageOption: Identifiable {
        let id: String
        let label: String
        let shortLabel: String

        init(id: String, label: String, shortLabel: String? = nil) {
            self.id = id
            self.label = label
            self.shortLabel = shortLabel ?? label
        }
    }

    private let sourceLanguageOptions: [LanguageOption] = [
        LanguageOption(id: "auto", label: "Auto Detect", shortLabel: "Auto"),
        LanguageOption(id: "ko", label: "Korean", shortLabel: "Korean"),
        LanguageOption(id: "en", label: "English", shortLabel: "English"),
        LanguageOption(id: "ja", label: "Japanese", shortLabel: "Japanese"),
        LanguageOption(id: "zh-Hans", label: "Chinese (Simplified)", shortLabel: "Chinese"),
        LanguageOption(id: "es", label: "Spanish", shortLabel: "Spanish"),
        LanguageOption(id: "fr", label: "French", shortLabel: "French"),
        LanguageOption(id: "de", label: "German", shortLabel: "German")
    ]

    private let targetLanguageOptions: [LanguageOption] = [
        LanguageOption(id: "ko", label: "Korean", shortLabel: "Korean"),
        LanguageOption(id: "en", label: "English", shortLabel: "English"),
        LanguageOption(id: "ja", label: "Japanese", shortLabel: "Japanese"),
        LanguageOption(id: "zh-Hans", label: "Chinese (Simplified)", shortLabel: "Chinese"),
        LanguageOption(id: "es", label: "Spanish", shortLabel: "Spanish"),
        LanguageOption(id: "fr", label: "French", shortLabel: "French"),
        LanguageOption(id: "de", label: "German", shortLabel: "German")
    ]

    private enum Layout {
        static let historyPanelWidth: CGFloat = 400
        static let mainContentMinWidth: CGFloat = 740
        static let inlineHistoryMinWidth: CGFloat = historyPanelWidth + mainContentMinWidth
        static let headerHeight: CGFloat = 36
        static let headerLeadingPadding: CGFloat = 16
        static let headerTrailingPadding: CGFloat = 16
        static let headerLanguageSpacing: CGFloat = 16
        static let headerSpacing: CGFloat = 16
        static let inputPaneMinWidth: CGFloat = 200
        static let outputPaneMinWidth: CGFloat = 200
        static let insightsPaneWidth: CGFloat = 220
        static let windowMinWidth: CGFloat = historyPanelWidth + 800 + 1
        static let windowMinHeight: CGFloat = 500
    }

    private struct LanguageMenuButton: View {
        @Environment(\.theme) private var theme
        let options: [LanguageOption]
        @Binding var selection: String
        let isPrimary: Bool

        @State private var isMenuPresented = false
        @State private var isHovered = false
        @State private var hoveredOptionID: String?

        var body: some View {
            Button(action: { isMenuPresented.toggle() }) {
                HStack(spacing: 4) {
                    Text(currentLabel)
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(0.5)
                        .foregroundColor(isPrimary ? theme.primaryColor : theme.textSecondary)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundColor(isPrimary ? theme.primaryColor : theme.textTertiary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(isHovered ? theme.buttonSecondaryHover : Color.clear)
                )
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isHovered = hovering
            }
            .popover(isPresented: $isMenuPresented, arrowEdge: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(options) { option in
                        Button(action: {
                            selection = option.id
                            isMenuPresented = false
                        }) {
                            HStack(spacing: 8) {
                                Text(option.label)
                                    .font(.system(size: 12, weight: option.id == selection ? .semibold : .regular))
                                    .foregroundColor(theme.textPrimary)
                                Spacer(minLength: 8)
                                if option.id == selection {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundColor(theme.primaryColor)
                                }
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(hoveredOptionID == option.id ? theme.buttonSecondaryHover : Color.clear)
                            .cornerRadius(6)
                        }
                        .buttonStyle(.plain)
                        .onHover { hovering in
                            hoveredOptionID = hovering ? option.id : nil
                        }
                    }
                }
                .padding(8)
                .frame(minWidth: 180)
                .background(theme.glassPanelBackground)
            }
        }

        private var currentLabel: String {
            options.first { $0.id == selection }?.shortLabel.uppercased() ?? "SELECT"
        }
    }

    var body: some View {
        GeometryReader { proxy in
            let showsInlineHistory = proxy.size.width >= Layout.inlineHistoryMinWidth

            ZStack {
                GlowBackgroundView()

                VStack(spacing: 0) {
                    headerView

                    Rectangle()
                        .fill(theme.borderColor)
                        .frame(height: 1)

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
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeInOut(duration: 0.3), value: isSidebarOpen)
        }
        .frame(minWidth: Layout.windowMinWidth, minHeight: Layout.windowMinHeight)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .darkGlassBackground()
        .ignoresSafeArea()
        .overlay(
            VStack(spacing: 0) {
                Spacer()
                Rectangle()
                    .fill(theme.borderColor)
                    .frame(height: 1)
            }
            .ignoresSafeArea()
        )
        .overlay(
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
        )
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

    private var sidebarOverlay: some View {
        ZStack(alignment: .leading) {
            Color.clear
                .contentShape(Rectangle())
                .ignoresSafeArea()
                .onTapGesture {
                    isSidebarOpen = false
                }

            sidebarPanel
                .background(theme.windowBackground)
        }
        .transition(.move(edge: .leading))
    }

    // MARK: - Main Content
    private var mainContent: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                inputPane
                    .frame(minWidth: Layout.inputPaneMinWidth, maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()

                Rectangle()
                    .fill(theme.dividerColor)
                    .frame(width: 1)

                outputPane
                    .frame(minWidth: Layout.outputPaneMinWidth, maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()

                Rectangle()
                    .fill(theme.dividerColor)
                    .frame(width: 1)

                insightsPane
                    .frame(width: Layout.insightsPaneWidth)
                    .clipped()
            }

            Rectangle()
                .fill(theme.dividerColor)
                .frame(height: 1)

            footerView
        }
    }

    // MARK: - Header View
    private var headerView: some View {
        HStack(spacing: Layout.headerSpacing) {
            Button(action: { isSidebarOpen.toggle() }) {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(isSidebarOpen ? theme.primaryColor : theme.textTertiary)
            }
            .buttonStyle(.plain)
            .help("Toggle Sidebar")

            HStack(spacing: Layout.headerLanguageSpacing) {
                LanguageMenuButton(options: sourceLanguageOptions, selection: $sourceLanguage, isPrimary: false)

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

                LanguageMenuButton(options: targetLanguageOptions, selection: $targetLanguage, isPrimary: true)
            }

            Spacer()

            HeaderIconButton(icon: "gear", action: openSettings)
                .help("Settings")
        }
        .padding(.leading, coordinator.trafficLightEndX + Layout.headerSpacing)
        .padding(.trailing, Layout.headerTrailingPadding)
        .frame(height: max(Layout.headerHeight, 2 * coordinator.trafficLightMidY))
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.clear)
    }

    // MARK: - Swap Languages
    private func swapLanguages() {
        guard sourceLanguage != "auto" else { return }
        let temp = sourceLanguage
        sourceLanguage = targetLanguage
        targetLanguage = temp
    }

    // MARK: - Input Pane (Left)
    private var inputPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                TextEditor(text: $inputText)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundColor(theme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .scrollIndicators(.never)
                    .background(Color.clear)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 8)

                if inputText.isEmpty {
                    Text("Type or paste text to translate...")
                        .font(.system(size: 15))
                        .foregroundColor(theme.textPlaceholder)
                        .padding(.horizontal, 13)
                        .padding(.top, 8)
                        .allowsHitTesting(false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack {
                Text("\(inputText.count) / 2000")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(theme.textTertiary)
                Spacer()

                if !viewModel.messages.isEmpty {
                    Button(action: {
                        viewModel.clearHistory()
                        inputText = ""
                    }) {
                        Image(systemName: "trash")
                            .font(.system(size: 14))
                            .foregroundColor(theme.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.delete, modifiers: .command)
                    .help("Clear")
                }

                Button(action: {}) {
                    Image(systemName: "mic")
                        .font(.system(size: 14))
                        .foregroundColor(theme.textTertiary)
                }
                .buttonStyle(.plain)
                .help("Voice input")
            }
            .padding(.top, 8)
        }
        .padding(16)
    }

    // MARK: - Output Pane (Center)
    private var outputPane: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // 원본 텍스트 단어 토큰 뷰
                    if let originalText = viewModel.lastOriginalText,
                       viewModel.lastTranslationText != nil {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("ORIGINAL")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(theme.textTertiary)
                                .tracking(1.5)

                            WordTokenizedView(
                                text: originalText,
                                savedWords: vocabularyViewModel.savedWordTexts,
                                selectedWord: selectedWordForSave,
                                onWordTap: { word in
                                    handleWordSelection(word)
                                }
                            )

                            if let word = selectedWordForSave {
                                wordMeaningPanel(word: word)
                            }

                            if let feedback = addedWordFeedback {
                                HStack(spacing: 4) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 10))
                                        .foregroundColor(.green)
                                    Text(feedback)
                                        .font(.system(size: 10))
                                        .foregroundColor(theme.textSecondary)
                                }
                                .transition(.opacity)
                            }

                            Rectangle()
                                .fill(theme.dividerColor)
                                .frame(height: 1)
                                .padding(.vertical, 4)
                        }
                    }

                    if let lastTranslationText = viewModel.lastTranslationText {
                        Text(lastTranslationText)
                            .font(.system(size: 15))
                            .foregroundColor(theme.primaryColor)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    } else if viewModel.isLoading {
                        HStack {
                            ProgressView()
                                .scaleEffect(0.7)
                                .tint(theme.primaryColor)
                            Text("Translating...")
                                .font(.system(size: 13))
                                .foregroundColor(theme.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    } else if let errorMessage = viewModel.errorMessage {
                        Text(errorMessage)
                            .font(.system(size: 13))
                            .foregroundColor(.red.opacity(0.8))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Text("Translation will appear here...")
                            .font(.system(size: 15))
                            .foregroundColor(theme.textPlaceholder)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
            }
            .scrollIndicators(.never)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: 6) {
                Circle()
                    .fill(Color.green.opacity(0.5))
                    .frame(width: 6, height: 6)
                Text("ACCURATE \u{2022} \(aiProviderDisplayName)")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(theme.textTertiary)
                    .tracking(-0.3)

                Spacer()

                if viewModel.lastTranslationText != nil {
                    HStack(spacing: 8) {
                        Button(action: copyTranslation) {
                            Image(systemName: "doc.on.doc")
                                .font(.system(size: 14))
                                .foregroundColor(theme.textTertiary)
                        }
                        .buttonStyle(.plain)
                        .help("Copy")

                        Button(action: {}) {
                            Image(systemName: "speaker.wave.2")
                                .font(.system(size: 14))
                                .foregroundColor(theme.textTertiary)
                        }
                        .buttonStyle(.plain)
                        .help("Speak")
                    }
                    .opacity(isHoveringOutput ? 1 : 0.5)
                    .animation(.easeInOut(duration: 0.15), value: isHoveringOutput)
                }
            }
            .padding(.top, 8)
        }
        .padding(16)
        .onHover { isHoveringOutput = $0 }
    }

    // MARK: - AI Provider Display Name
    private var aiProviderDisplayName: String {
        let providerString = UserDefaults.standard.string(forKey: "apiProvider") ?? AIProvider.claude.rawValue
        let provider = AIProvider(rawValue: providerString) ?? .claude
        return provider.displayName.uppercased()
    }

    // MARK: - Insights Pane (Right)
    private var insightsPane: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("AI INSIGHTS")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(theme.textTertiary)
                .tracking(1.5)
                .padding(.horizontal, 4)

            if viewModel.hasFollowUpResults {
                ScrollView {
                    VStack(spacing: 10) {
                        if let grammar = viewModel.lastGrammarExplanation {
                            InsightCard(
                                icon: "lightbulb",
                                iconColor: theme.primaryColor,
                                title: "Grammar Tip",
                                content: grammar
                            )
                        }

                        if let alternatives = viewModel.lastAlternativeSuggestions {
                            InsightCard(
                                icon: "sparkles",
                                iconColor: Color.purple,
                                title: "Daily Usage",
                                content: alternatives
                            )
                        }

                        if let vocabulary = viewModel.lastVocabularyExplanation {
                            InsightCard(
                                icon: "character.book.closed",
                                iconColor: Color.orange,
                                title: "Vocabulary",
                                content: vocabulary
                            )
                        }
                    }
                }
            } else if viewModel.isLoading && viewModel.hasRequestedFollowUp {
                HStack {
                    ProgressView()
                        .scaleEffect(0.6)
                        .tint(theme.primaryColor)
                    Text("Generating...")
                        .font(.system(size: 11))
                        .foregroundColor(theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
            } else if viewModel.canShowFollowUpButtons {
                insightFollowUpButtons
            } else {
                Text("Translate text to see AI insights")
                    .font(.system(size: 11))
                    .foregroundColor(theme.textPlaceholder)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 8)
            }

            Spacer()
        }
        .padding(12)
    }

    // MARK: - Insight Follow-up Buttons
    private var insightFollowUpButtons: some View {
        VStack(spacing: 8) {
            InsightActionButton(
                icon: "lightbulb",
                title: "Grammar Tips",
                description: "Explain grammar patterns",
                action: { viewModel.explainGrammar() }
            )

            InsightActionButton(
                icon: "sparkles",
                title: "Alternatives",
                description: "Other ways to say it",
                action: { viewModel.suggestAlternatives() }
            )

            InsightActionButton(
                icon: "character.book.closed",
                title: "Vocabulary",
                description: "Word explanations",
                action: { viewModel.explainVocabulary() }
            )
        }
    }

    // MARK: - Copy Translation
    private func copyTranslation() {
        guard let text = viewModel.lastTranslationText else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    // MARK: - Footer View
    private var footerView: some View {
        HStack(spacing: 12) {
            HStack(spacing: 16) {
                FooterTextButton(
                    icon: "clock.arrow.circlepath",
                    label: "History",
                    action: {
                        if isSidebarOpen && sidebarTab == .history {
                            isSidebarOpen = false
                        } else {
                            sidebarTab = .history
                            isSidebarOpen = true
                        }
                    }
                )
                FooterTextButton(icon: "character.book.closed", label: "Vocab", action: {
                    if isSidebarOpen && sidebarTab == .vocabulary {
                        isSidebarOpen = false
                    } else {
                        sidebarTab = .vocabulary
                        isSidebarOpen = true
                    }
                })
            }

            Spacer()

            Button(action: translateAction) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 14))
                    Text("Translate")
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
            }
            .buttonStyle(GlassPrimaryButtonStyle(isDisabled: inputText.isEmpty || viewModel.isLoading))
            .disabled(inputText.isEmpty || viewModel.isLoading)
            .keyboardShortcut(.return, modifiers: .command)
            .help("Translate (Cmd+Return)")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .overlay(Rectangle().fill(theme.borderColor).frame(height: 1), alignment: .top)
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
        if !sourceLanguageOptions.map(\.id).contains(sourceLanguage) {
            sourceLanguage = "auto"
        }

        if !targetLanguageOptions.map(\.id).contains(targetLanguage) {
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

    // MARK: - Helpers

    private func composeMeaningText(_ info: WordMeaningInfo?) -> String {
        guard let info else { return "" }
        var parts = [info.meaning]
        if !info.usage.isEmpty {
            parts.append(info.usage)
        }
        if let forms = info.forms, !forms.isEmpty {
            parts.append(forms)
        }
        return parts.joined(separator: " / ")
    }

    private func formsLabelsView(_ forms: String) -> some View {
        HStack(spacing: 6) {
            ForEach(Array(parseFormEntries(forms).enumerated()), id: \.offset) { _, entry in
                HStack(spacing: 3) {
                    Text(entry.label)
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(theme.primaryColor)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(theme.primaryColor.opacity(0.15))
                        .cornerRadius(3)

                    Text(entry.value)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(theme.textTertiary)
                }
            }
        }
    }

    private struct FormEntry {
        let label: String
        let value: String
    }

    private func parseFormEntries(_ forms: String) -> [FormEntry] {
        forms.components(separatedBy: ",")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .compactMap { part in
                guard let colonIndex = part.firstIndex(of: ":") else {
                    return FormEntry(label: part, value: "")
                }
                let label = String(part[part.startIndex..<colonIndex]).trimmingCharacters(in: .whitespaces)
                let value = String(part[part.index(after: colonIndex)...]).trimmingCharacters(in: .whitespaces)
                return FormEntry(label: label, value: value)
            }
    }

    // MARK: - Word Meaning Panel

    private func wordMeaningPanel(word: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header: 단어 + 활용형 라벨 + Save 버튼
            HStack {
                Text(word)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(theme.primaryColor)

                if let info = selectedWordMeaning,
                   let base = info.baseForm, !base.isEmpty {
                    Text("(\(base))")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(theme.textSecondary)
                }

                if let info = selectedWordMeaning,
                   let forms = info.forms, !forms.isEmpty {
                    formsLabelsView(forms)
                }

                Spacer()

                if !isLookingUpWord, selectedWordMeaning != nil {
                    if vocabularyViewModel.savedWordTexts.contains(word.lowercased()) {
                        Button(action: {
                            vocabularyViewModel.searchText = word
                            sidebarTab = .vocabulary
                            isSidebarOpen = true
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "character.book.closed")
                                    .font(.system(size: 11))
                                Text("Vocab")
                                    .font(.system(size: 11, weight: .medium))
                            }
                            .foregroundColor(theme.primaryColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(theme.buttonSecondaryBackground.opacity(0.5))
                            .cornerRadius(6)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(theme.borderColor, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button(action: { handleWordSave(word) }) {
                            HStack(spacing: 4) {
                                Image(systemName: "square.and.arrow.down")
                                    .font(.system(size: 11))
                                Text("Save")
                                    .font(.system(size: 11, weight: .medium))
                            }
                            .foregroundColor(isAddingWord ? theme.textTertiary : theme.primaryColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(theme.buttonSecondaryBackground.opacity(0.5))
                            .cornerRadius(6)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(theme.borderColor, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(isAddingWord)
                    }
                }
            }

            if isLookingUpWord {
                HStack(spacing: 4) {
                    ProgressView()
                        .scaleEffect(0.5)
                        .tint(theme.primaryColor)
                    Text("Looking up...")
                        .font(.system(size: 11))
                        .foregroundColor(theme.textTertiary)
                }
                .padding(.top, 8)
            } else if let info = selectedWordMeaning {
                VStack(alignment: .leading, spacing: 10) {
                    // Meaning 섹션
                    meaningSection(label: "Meaning", content: info.meaning)

                    // Usage 섹션
                    if !info.usage.isEmpty {
                        meaningSection(label: "Usage", content: info.usage)
                    }
                }
                .padding(.top, 8)
            }
        }
        .padding(10)
        .background(theme.buttonSecondaryBackground.opacity(0.3))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(theme.borderColor, lineWidth: 1)
        )
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private func meaningSection(label: String, content: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .bold))
                .foregroundColor(theme.textTertiary)
                .tracking(1.0)

            Text(content)
                .font(.system(size: 11))
                .foregroundColor(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Word Selection Handler

    private func handleWordSelection(_ word: String) {
        guard !word.isEmpty else { return }

        withAnimation(.easeInOut(duration: 0.2)) {
            if selectedWordForSave == word {
                selectedWordForSave = nil
                selectedWordMeaning = nil
                isLookingUpWord = false
                return
            }

            selectedWordForSave = word
            selectedWordMeaning = nil
        }

        lookupWordMeaning(word)
    }

    private func lookupWordMeaning(_ word: String) {
        guard let originalText = viewModel.lastOriginalText else { return }

        isLookingUpWord = true

        Task {
            do {
                let meaning = try await viewModel.lookupWordMeaning(word: word, sentence: originalText)
                guard selectedWordForSave == word else { return }
                withAnimation(.easeInOut(duration: 0.15)) {
                    selectedWordMeaning = meaning
                }
            } catch {
                guard selectedWordForSave == word else { return }
                withAnimation(.easeInOut(duration: 0.15)) {
                    selectedWordMeaning = WordMeaningInfo(
                        meaning: "Failed to look up meaning",
                        usage: "",
                        forms: nil,
                        baseForm: nil
                    )
                }
            }
            isLookingUpWord = false
        }
    }

    // MARK: - Word Save Handler

    private func handleWordSave(_ word: String) {
        guard !word.isEmpty,
              let originalText = viewModel.lastOriginalText,
              let translationText = viewModel.lastTranslationText else { return }

        guard !isAddingWord else { return }

        isAddingWord = true
        addedWordFeedback = nil

        let meaningText = composeMeaningText(selectedWordMeaning)

        Task {
            let vocabularyWord = VocabularyWord(
                word: word,
                meaning: meaningText,
                originalSentence: originalText,
                translatedSentence: translationText,
                sourceLanguage: sourceLanguage,
                targetLanguage: targetLanguage
            )

            await vocabularyViewModel.addWord(vocabularyWord)

            withAnimation(.easeInOut(duration: 0.2)) {
                selectedWordForSave = nil
                selectedWordMeaning = nil
                addedWordFeedback = "'\(word)' saved"
            }

            isAddingWord = false
            clearFeedbackAfterDelay()
        }
    }

    private func clearFeedbackAfterDelay() {
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation {
                addedWordFeedback = nil
            }
        }
    }
}

// MARK: - Insight Action Button
struct InsightActionButton: View {
    @Environment(\.theme) private var theme
    let icon: String
    let title: String
    let description: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 12))
                    .foregroundColor(theme.primaryColor)
                    .frame(width: 20)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(theme.textPrimary)
                    Text(description)
                        .font(.system(size: 9))
                        .foregroundColor(theme.textTertiary)
                }

                Spacer()
            }
            .padding(10)
            .background(isHovered ? theme.buttonSecondaryHover.opacity(0.5) : theme.buttonSecondaryBackground.opacity(0.3))
            .overlay(
                RoundedRectangle(cornerRadius: GlassRadius.small)
                    .stroke(theme.borderColor, lineWidth: 1)
            )
            .cornerRadius(GlassRadius.small)
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Follow-up Button Component (Legacy - kept for compatibility)
struct FollowUpButton: View {
    @Environment(\.theme) private var theme
    let title: String
    let systemImage: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.system(size: 10))
                Text(title)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundColor(theme.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isHovered ? theme.buttonSecondaryHover : theme.buttonSecondaryBackground)
            .cornerRadius(GlassRadius.small)
            .overlay(
                RoundedRectangle(cornerRadius: GlassRadius.small)
                    .stroke(theme.borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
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
