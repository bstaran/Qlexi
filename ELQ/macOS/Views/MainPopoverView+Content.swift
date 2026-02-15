//
//  MainPopoverView+Content.swift
//  ELQ
//

import SwiftUI

// MARK: - Content Views

extension MainPopoverView {

    // MARK: - Window Title Bar

    @ViewBuilder
    var windowTitleBar: some View {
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
                .fill(Color.white.opacity(0.15))
                .frame(height: 1)
        }
    }

    // MARK: - Main Content Area

    @ViewBuilder
    var mainContentArea: some View {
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

    var translationContent: some View {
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

    var settingsContent: some View {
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

    // MARK: - Settings Header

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

    var borderOverlays: some View {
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
}
