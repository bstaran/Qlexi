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
        VStack(spacing: 0) {
            // 상단 헤더
            headerView

            Divider()

            // 메인 콘텐츠
            VStack(spacing: 12) {
                languageSection

                // 입력 영역
                inputSection

                // 버튼 영역
                buttonSection

                // 에러 메시지
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 12))
                        .foregroundColor(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                // 결과 영역
                resultSection
            }
            .padding(16)

            Divider()

            // 하단 푸터
            footerView
        }
        .frame(width: 400, height: 500)
        .background(Color(NSColor.windowBackgroundColor))
        .onAppear {
            viewModel.refreshAIService()
            normalizeLanguageSelection()
            handlePendingActionIfNeeded()
        }
        .onChange(of: coordinator.pendingAction) { _ in
            handlePendingActionIfNeeded()
        }
    }

    // MARK: - Language Section
    private var languageSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("번역 언어")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("원본")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)

                    Picker("원본 언어", selection: $sourceLanguage) {
                        ForEach(sourceLanguageOptions) { option in
                            Text(option.label).tag(option.id)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "arrow.right")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)

                VStack(alignment: .leading, spacing: 4) {
                    Text("대상")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)

                    Picker("대상 언어", selection: $targetLanguage) {
                        ForEach(targetLanguageOptions) { option in
                            Text(option.label).tag(option.id)
                        }
                    }
                    .labelsHidden()
                    .pickerStyle(.menu)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - Header View
    private var headerView: some View {
        HStack {
            Text("ELQ")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.primary)

            Spacer()

            if !viewModel.messages.isEmpty {
                Button(action: { viewModel.clearHistory() }) {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.delete, modifiers: .command)
                .help("대화 기록 삭제 (⌘⌫)")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(NSColor.controlBackgroundColor))
    }

    // MARK: - Input Section
    private var inputSection: some View {
        ZStack(alignment: .topLeading) {
            TextEditor(text: $inputText)
                .font(.system(size: 13))
                .scrollContentBackground(.hidden)
                .background(Color(NSColor.textBackgroundColor))
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(Color(NSColor.separatorColor), lineWidth: 1)
                )

            if inputText.isEmpty {
                Text("번역할 텍스트를 입력하세요...")
                    .font(.system(size: 13))
                    .foregroundColor(Color(NSColor.placeholderTextColor))
                    .padding(.top, 8)
                    .padding(.leading, 5)
                    .allowsHitTesting(false)
            }
        }
        .frame(height: 120)
    }

    // MARK: - Button Section
    private var buttonSection: some View {
        HStack(spacing: 12) {
            Button(action: translateAction) {
                HStack(spacing: 6) {
                    if viewModel.isLoading {
                        ProgressView()
                            .scaleEffect(0.7)
                            .frame(width: 14, height: 14)
                    } else {
                        Image(systemName: "globe")
                            .font(.system(size: 12))
                    }
                    Text("번역")
                        .font(.system(size: 13, weight: .medium))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .disabled(inputText.isEmpty || viewModel.isLoading)
            .keyboardShortcut(.return, modifiers: .command)
            .help("번역 (⌘↩)")

            Button(action: askQuestionAction) {
                HStack(spacing: 6) {
                    Image(systemName: "questionmark.circle")
                        .font(.system(size: 12))
                    Text("질문하기")
                        .font(.system(size: 13, weight: .medium))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }
            .buttonStyle(.bordered)
            .disabled(inputText.isEmpty || viewModel.isLoading)
            .keyboardShortcut(.return, modifiers: [.command, .shift])
            .help("질문하기 (⌘⇧↩)")
        }
    }

    // MARK: - Result Section
    private var resultSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("결과")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)

            ScrollView {
                if let lastAssistantMessage = viewModel.messages.last(where: { $0.role == .assistant }) {
                    Text(lastAssistantMessage.content)
                        .font(.system(size: 13))
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                        .padding(12)
                } else {
                    Text("번역 또는 질문 결과가 여기에 표시됩니다.")
                        .font(.system(size: 13))
                        .foregroundColor(Color(NSColor.placeholderTextColor))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(NSColor.textBackgroundColor))
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(NSColor.separatorColor), lineWidth: 1)
            )
        }
    }

    // MARK: - Footer View
    private var footerView: some View {
        HStack {
            Spacer()

            Button(action: openSettings) {
                Image(systemName: "gear")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
            .keyboardShortcut(",", modifiers: .command)
            .help("설정 (⌘,)")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(NSColor.controlBackgroundColor))
    }

    // MARK: - Actions
    private func translateAction() {
        viewModel.translate(text: inputText)
        inputText = ""
    }

    private func askQuestionAction() {
        viewModel.chat(text: inputText)
        inputText = ""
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


    private func startScreenCapture() {
        // TODO: 화면 캡처 + OCR 기능 구현
        // ScreenCaptureService와 OCRService 연동 필요
        print("화면 캡처 모드 시작")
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
        case .capture:
            startScreenCapture()
        }
    }
}

#Preview {
    MainPopoverView()
}
