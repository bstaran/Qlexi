//
//  MainPopoverView.swift
//  ELQ
//
//  Created by BongChun An on 1/18/26.
//

import SwiftUI

struct MainPopoverView: View {
    @State private var viewModel = ChatViewModel()
    @State private var inputText: String = ""
    @State private var coordinator: MainWindowCoordinator
    @State private var isHistoryPanelOpen = false
    @State private var historyViewModel = HistoryViewModel()
    @AppStorage("sourceLanguage") private var sourceLanguage = "auto"
    @AppStorage("targetLanguage") private var targetLanguage = "en"

    init(coordinator: MainWindowCoordinator = MainWindowCoordinator()) {
        _coordinator = State(initialValue: coordinator)
    }

    private struct LanguageOption: Identifiable {
        let id: String
        let label: String
    }

    private let sourceLanguageOptions: [LanguageOption] = [
        LanguageOption(id: "auto", label: "자동 감지"),
        LanguageOption(id: "ko", label: "한국어"),
        LanguageOption(id: "en", label: "영어"),
        LanguageOption(id: "ja", label: "일본어"),
        LanguageOption(id: "zh-Hans", label: "중국어(간체)"),
        LanguageOption(id: "es", label: "스페인어"),
        LanguageOption(id: "fr", label: "프랑스어"),
        LanguageOption(id: "de", label: "독일어")
    ]

    private let targetLanguageOptions: [LanguageOption] = [
        LanguageOption(id: "ko", label: "한국어"),
        LanguageOption(id: "en", label: "영어"),
        LanguageOption(id: "ja", label: "일본어"),
        LanguageOption(id: "zh-Hans", label: "중국어(간체)"),
        LanguageOption(id: "es", label: "스페인어"),
        LanguageOption(id: "fr", label: "프랑스어"),
        LanguageOption(id: "de", label: "독일어")
    ]

    var body: some View {
        ZStack {
            // Glow 배경 효과
            GlowBackgroundView()

            // 메인 콘텐츠 (History 패널 + 메인 콘텐츠)
            HStack(spacing: 0) {
                // History 사이드 패널
                if isHistoryPanelOpen {
                    HistoryPanelView(
                        isPresented: $isHistoryPanelOpen,
                        historyViewModel: historyViewModel,
                        onSelectSession: { session in
                            viewModel.loadSession(session)
                            inputText = viewModel.lastOriginalText ?? ""
                        }
                    )
                    .frame(width: 300)
                    .transition(.move(edge: .leading))

                    Rectangle()
                        .fill(GlassTheme.dividerColor)
                        .frame(width: 1)
                }

                // 기존 메인 콘텐츠
                mainContent
                    .frame(maxWidth: .infinity)
            }
            .animation(.easeInOut(duration: 0.3), value: isHistoryPanelOpen)
        }
        .frame(minWidth: 700, minHeight: 350)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .darkGlassBackground()
        .overlay(
            // 하단, 좌우 테두리만 (상단은 타이틀바와 연결)
            VStack(spacing: 0) {
                Spacer()
                Rectangle()
                    .fill(GlassTheme.borderColor)
                    .frame(height: 1)
            }
        )
        .overlay(
            HStack(spacing: 0) {
                Rectangle()
                    .fill(GlassTheme.borderColor)
                    .frame(width: 1)
                Spacer()
                Rectangle()
                    .fill(GlassTheme.borderColor)
                    .frame(width: 1)
            }
        )
        .ignoresSafeArea()
        .onAppear {
            viewModel.refreshAIService()
            normalizeLanguageSelection()
            handlePendingActionIfNeeded()
        }
        .onChange(of: coordinator.pendingAction) { _ in
            handlePendingActionIfNeeded()
        }
    }

    // MARK: - Main Content
    private var mainContent: some View {
        VStack(spacing: 0) {
            // 상단 헤더 (트래픽 라이트 버튼 영역 포함)
            headerView

            // 구분선
            Rectangle()
                .fill(GlassTheme.dividerColor)
                .frame(height: 1)

            // 메인 콘텐츠 영역 (좌우 분리)
            HStack(spacing: 0) {
                // 왼쪽: 입력 영역
                inputPane
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                // 구분선
                Rectangle()
                    .fill(GlassTheme.dividerColor)
                    .frame(width: 1)

                // 오른쪽: 출력 영역
                outputPane
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black.opacity(0.1))

                // 구분선
                Rectangle()
                    .fill(GlassTheme.dividerColor)
                    .frame(width: 1)

                // 오른쪽: 설명 영역
                explanationPane
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.black.opacity(0.1))
            }

            // 구분선
            Rectangle()
                .fill(GlassTheme.dividerColor)
                .frame(height: 1)

            // 하단 푸터
            footerView
        }
    }

    // MARK: - Header View
    private var headerView: some View {
        HStack {
            Spacer()

            if !viewModel.messages.isEmpty {
                Button(action: {
                    viewModel.clearHistory()
                    inputText = ""
                }) {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundColor(GlassTheme.textSecondary)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.delete, modifiers: .command)
                .help("대화 기록 삭제 (⌘⌫)")
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 28) // 트래픽 라이트 버튼 아래로 콘텐츠 시작
        .padding(.bottom, 8)
    }

    // MARK: - Input Pane (Left)
    private var inputPane: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 원본 언어 선택
            HStack {
                Text("원본")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(GlassTheme.textTertiary)
                    .textCase(.uppercase)
                    .tracking(1)

                Spacer()

                languagePicker(
                    selection: $sourceLanguage,
                    options: sourceLanguageOptions
                )
            }

            // 입력 텍스트 영역
            ZStack(alignment: .topLeading) {
                TextEditor(text: $inputText)
                    .font(.system(size: 14, weight: .light))
                    .foregroundColor(GlassTheme.textPrimary)
                    .scrollContentBackground(.hidden)
                    .background(Color.clear)
                    .padding(4)

                if inputText.isEmpty {
                    Text("번역할 텍스트를 입력하세요...")
                        .font(.system(size: 14, weight: .light))
                        .foregroundColor(GlassTheme.textPlaceholder)
                        .padding(.top, 12)
                        .padding(.leading, 8)
                        .allowsHitTesting(false)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .glassInput(cornerRadius: 10)
        }
        .padding(16)
    }

    // MARK: - Output Pane (Right)
    private var outputPane: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 대상 언어 선택 + 액션 버튼
            HStack {
                Text("번역")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(GlassTheme.primaryColor.opacity(0.8))
                    .textCase(.uppercase)
                    .tracking(1)

                Spacer()

                // 액션 버튼들
                HStack(spacing: 8) {
                    // 복사 버튼
                    if let lastTranslationText = viewModel.lastTranslationText {
                        Button(action: {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(lastTranslationText, forType: .string)
                        }) {
                            Image(systemName: "doc.on.doc")
                                .font(.system(size: 12))
                                .foregroundColor(GlassTheme.textSecondary)
                        }
                        .buttonStyle(.plain)
                        .help("복사")
                    }
                }

                languagePicker(
                    selection: $targetLanguage,
                    options: targetLanguageOptions
                )
            }

            // 결과 영역
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if let lastTranslationText = viewModel.lastTranslationText {
                        Text(lastTranslationText)
                            .font(.system(size: 14, weight: .light))
                            .foregroundColor(GlassTheme.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                            .padding(12)
                    } else if viewModel.isLoading {
                        HStack {
                            ProgressView()
                                .scaleEffect(0.7)
                                .tint(GlassTheme.primaryColor)
                            Text("번역 중...")
                                .font(.system(size: 13))
                                .foregroundColor(GlassTheme.textSecondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                    } else if let errorMessage = viewModel.errorMessage {
                        Text(errorMessage)
                            .font(.system(size: 13))
                            .foregroundColor(.red.opacity(0.8))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                    } else {
                        Text("번역 결과가 여기에 표시됩니다.")
                            .font(.system(size: 14, weight: .light))
                            .foregroundColor(GlassTheme.textPlaceholder)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                    }

                    // 후속 질문 버튼
                    if viewModel.canShowFollowUpButtons {
                        followUpButtons
                            .padding(.horizontal, 12)
                            .padding(.bottom, 12)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .glassInput(cornerRadius: 10)
        }
        .padding(16)
    }

    // MARK: - Explanation Pane (Right)
    private var isExplanationActive: Bool {
        viewModel.hasRequestedFollowUp || viewModel.hasFollowUpResults
    }

    private var explanationPane: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("설명")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(isExplanationActive ? GlassTheme.primaryColor.opacity(0.8) : GlassTheme.textPlaceholder)
                    .textCase(.uppercase)
                    .tracking(1)

                Spacer()
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    if viewModel.hasRequestedFollowUp {
                        if viewModel.isLoading {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.7)
                                    .tint(GlassTheme.primaryColor)
                                Text("설명 생성 중...")
                                    .font(.system(size: 13))
                                    .foregroundColor(GlassTheme.textSecondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        if let errorMessage = viewModel.errorMessage {
                            Text(errorMessage)
                                .font(.system(size: 13))
                                .foregroundColor(.red.opacity(0.8))
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        if viewModel.hasFollowUpResults {
                            followUpResultsContent
                        } else if !viewModel.isLoading && viewModel.errorMessage == nil {
                            Text("설명 결과가 여기에 표시됩니다.")
                                .font(.system(size: 13, weight: .light))
                                .foregroundColor(GlassTheme.textPlaceholder)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    } else {
                        Text("문법, 다른 표현, 단어 버튼을 눌러 설명을 생성하세요.")
                            .font(.system(size: 13, weight: .light))
                            .foregroundColor(GlassTheme.textPlaceholder)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .glassInput(cornerRadius: 10)
            .opacity(isExplanationActive ? 1 : 0.55)
            .allowsHitTesting(isExplanationActive)
        }
        .padding(16)
    }

    // MARK: - Language Picker
    private func languagePicker(selection: Binding<String>, options: [LanguageOption]) -> some View {
        Menu {
            ForEach(options) { option in
                Button(option.label) {
                    selection.wrappedValue = option.id
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(options.first { $0.id == selection.wrappedValue }?.label ?? "선택")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(GlassTheme.textPrimary)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundColor(GlassTheme.textSecondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .glassButton(cornerRadius: 6)
        }
        .menuStyle(.borderlessButton)
    }

    // MARK: - Follow-up Buttons
    private var followUpButtons: some View {
        HStack(spacing: 8) {
            FollowUpButton(
                title: "문법",
                systemImage: "text.book.closed",
                action: { viewModel.explainGrammar() }
            )

            FollowUpButton(
                title: "다른 표현",
                systemImage: "arrow.triangle.2.circlepath",
                action: { viewModel.suggestAlternatives() }
            )

            FollowUpButton(
                title: "단어",
                systemImage: "character.book.closed",
                action: { viewModel.explainVocabulary() }
            )
        }
    }

    private var followUpResultsContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let grammar = viewModel.lastGrammarExplanation {
                followUpResultCard(title: "문법", text: grammar)
            }

            if let alternatives = viewModel.lastAlternativeSuggestions {
                followUpResultCard(title: "다른 표현", text: alternatives)
            }

            if let vocabulary = viewModel.lastVocabularyExplanation {
                followUpResultCard(title: "단어", text: vocabulary)
            }
        }
    }

    private func followUpResultCard(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(GlassTheme.textSecondary)

            Text(text)
                .font(.system(size: 13, weight: .light))
                .foregroundColor(GlassTheme.textPrimary)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(GlassTheme.cardBackground)
        .cornerRadius(6)
    }

    // MARK: - Footer View
    private var footerView: some View {
        HStack(spacing: 12) {
            // History, Saved 버튼
            HStack(spacing: 8) {
                FooterIconButton(
                    icon: "clock.arrow.circlepath",
                    label: "History",
                    action: { isHistoryPanelOpen.toggle() }
                )
                FooterIconButton(icon: "bookmark", label: "Saved")
            }

            Spacer()

            // 글자 수 카운터
            Text("\(inputText.count) / 5000")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(GlassTheme.textTertiary)

            // 설정 버튼
            Button(action: openSettings) {
                Image(systemName: "gear")
                    .font(.system(size: 14))
                    .foregroundColor(GlassTheme.textSecondary)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(",", modifiers: .command)
            .help("설정 (⌘,)")

            // 번역 버튼
            Button(action: translateAction) {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 12))
                    Text("번역")
                        .font(.system(size: 13, weight: .semibold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .buttonStyle(GlassPrimaryButtonStyle(isDisabled: inputText.isEmpty || viewModel.isLoading))
            .disabled(inputText.isEmpty || viewModel.isLoading)
            .keyboardShortcut(.return, modifiers: .command)
            .help("번역 (⌘↩)")
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(GlassTheme.footerBackground)
    }

    // MARK: - Actions
    private func translateAction() {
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
            // 약간의 딜레이 후 번역 실행
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                translateAction()
            }
        }
    }
}

// MARK: - Follow-up Button Component
struct FollowUpButton: View {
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
            .foregroundColor(GlassTheme.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isHovered ? GlassTheme.buttonSecondaryHover : GlassTheme.buttonSecondaryBackground)
            .cornerRadius(6)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(GlassTheme.borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

#Preview {
    MainPopoverView()
}
