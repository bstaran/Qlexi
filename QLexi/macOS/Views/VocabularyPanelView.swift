//
//  VocabularyPanelView.swift
//  QLexi
//

import SwiftUI

internal enum VocabularyPanelPhase: Equatable {
    case hidden
    case loading
    case error
    case empty
    case noResults

    internal static func resolve(
        isLoading: Bool,
        hasItems: Bool,
        hasError: Bool,
        hasVisibleItems: Bool
    ) -> VocabularyPanelPhase {
        if isLoading && !hasItems { return .loading }
        if hasError && !hasItems { return .error }
        if !hasItems { return .empty }
        if !hasVisibleItems { return .noResults }
        return .hidden
    }
}

struct VocabularyPanelView: View {
    // MARK: - Properties

    @Bindable var vocabularyViewModel: VocabularyViewModel
    let onGoToTranslate: (() -> Void)?
    let onRetranslate: ((String) -> Void)?

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    internal init(
        vocabularyViewModel: VocabularyViewModel,
        onGoToTranslate: (() -> Void)? = nil,
        onRetranslate: ((String) -> Void)? = nil,
        initialExpandedWordIDs: Set<UUID> = []
    ) {
        self.vocabularyViewModel = vocabularyViewModel
        self.onGoToTranslate = onGoToTranslate
        self.onRetranslate = onRetranslate
        _expandedWordIDs = State(initialValue: initialExpandedWordIDs)
    }

    // MARK: - State

    @State private var wordPendingDeletion: VocabularyWord?
    @State private var showClearConfirmation = false
    @State private var expandedWordIDs: Set<UUID> = []

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            vocabularyHeader

            ContentStage {
                wordList
                    .safeAreaInset(edge: .top, spacing: 0) { recoverableErrorBanner }
                    .overlay {
                        panelStateOverlay
                    }
            }
        }
        .alert(
            language.text(ko: "단어장 비우기", en: "Clear Vocabulary"),
            isPresented: $showClearConfirmation
        ) {
            Button(language.text(ko: "취소", en: "Cancel"), role: .cancel) {}
            Button(language.text(ko: "모두 삭제", en: "Clear All"), role: .destructive) {
                Task {
                    await vocabularyViewModel.deleteAllWords()
                }
            }
        } message: {
            Text(
                language.text(
                    ko: "저장된 모든 단어가 삭제됩니다. 이 작업은 되돌릴 수 없습니다.",
                    en: "All saved words will be deleted. This action cannot be undone."
                )
            )
        }
        .confirmationDialog(
            language.text(ko: "단어를 삭제할까요?", en: "Delete Word?"),
            isPresented: wordDeletionConfirmationBinding,
            presenting: wordPendingDeletion
        ) { word in
            Button(language.text(ko: "단어 삭제", en: "Delete Word"), role: .destructive) {
                wordPendingDeletion = nil
                Task {
                    await vocabularyViewModel.deleteWord(id: word.id)
                }
            }
            Button(language.text(ko: "취소", en: "Cancel"), role: .cancel) {
                wordPendingDeletion = nil
            }
        } message: { word in
            Text(
                language.text(
                    ko: "\(word.word) 단어가 단어장에서 영구적으로 삭제됩니다.",
                    en: "\(word.word) will be permanently removed from your vocabulary."
                )
            )
        }
    }

    // MARK: - Header

    private var vocabularyHeader: some View {
        WorkspaceHeader(height: MainPopoverView.Layout.workspaceHeaderHeight) {
            Text(language.text(ko: "단어장", en: "Vocabulary"))
                .font(typography.workspaceTitle)
        } trailing: {
            HStack(spacing: AppSpacing.small) {
                TextField(
                    language.text(ko: "단어 검색", en: "Search words"),
                    text: $vocabularyViewModel.searchText
                )
                    .textFieldStyle(.roundedBorder)
                    .frame(width: AppLayout.searchFieldWidth)
                    .accessibilityLabel(language.text(ko: "단어 검색", en: "Search words"))

                filterPicker

                IconButton(
                    "trash",
                    help: language.text(ko: "저장된 단어 모두 삭제", en: "Delete all saved words"),
                    accessibilityLabel: language.text(ko: "단어장 비우기", en: "Clear vocabulary")
                ) {
                    showClearConfirmation = true
                }
                .disabled(vocabularyViewModel.words.isEmpty)
            }
        }
    }

    // MARK: - Filter

    private var filterPicker: some View {
        Picker(language.text(ko: "단어 필터", en: "Filter words"), selection: $vocabularyViewModel.filterStatus) {
            Text(language.text(ko: "전체", en: "All")).tag(nil as MemorizationStatus?)

            ForEach(MemorizationStatus.allCases, id: \.self) { status in
                Text(status.displayName(in: language)).tag(status as MemorizationStatus?)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .frame(width: 110)
        .help(language.text(ko: "암기 상태로 필터", en: "Filter by memorization status"))
    }

    // MARK: - Word List

    private var wordList: some View {
        List {
            ForEach(vocabularyViewModel.groupedWords) { group in
                Section {
                    ForEach(group.words) { word in
                        wordRow(word)
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .listRowInsets(
                                EdgeInsets(
                                    top: AppSpacing.xxSmall,
                                    leading: AppSpacing.large,
                                    bottom: AppSpacing.xxSmall,
                                    trailing: AppSpacing.large
                                )
                            )
                    }
                } header: {
                    HStack(spacing: AppSpacing.xSmall) {
                        Image(systemName: group.status.iconName)
                            .font(.system(size: AppLayout.iconSmall, weight: .medium))
                            .foregroundStyle(theme.textSecondary)
                            .accessibilityHidden(true)

                        Text(group.status.displayName(in: language))
                            .font(typography.metadataStrong)
                            .foregroundStyle(theme.textSecondary)

                        Text("\(group.words.count)")
                            .font(typography.metadata)
                            .foregroundStyle(theme.textSecondary)
                    }
                    .textCase(nil)
                    .padding(.top, AppSpacing.medium)
                    .padding(.bottom, AppSpacing.xSmall)
                }
            }
        }
        .listStyle(.inset)
        .tint(theme.brandPrimary)
    }

    // MARK: - Word Row

    private func wordRow(_ word: VocabularyWord) -> some View {
        VocabularyWordRow(
            word: word,
            isExpanded: expandedWordIDs.contains(word.id),
            onToggleExpand: {
                toggleExpanded(word.id)
            },
            onToggleStatus: {
                Task {
                    await vocabularyViewModel.toggleStatus(for: word)
                }
            }
        )
        .contextMenu {
            Button {
                Task {
                    await vocabularyViewModel.toggleStatus(for: word)
                }
            } label: {
                Label(
                    language.text(
                        ko: "\(word.status.next.displayName(in: language)) 상태로 변경",
                        en: "Mark as \(word.status.next.displayName(in: language))"
                    ),
                    systemImage: word.status.next.iconName
                )
            }

            if !word.originalSentence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button {
                    onRetranslate?(word.originalSentence)
                } label: {
                    Label(
                        language.text(ko: "문장 다시 번역", en: "Retranslate Sentence"),
                        systemImage: "arrow.triangle.2.circlepath"
                    )
                }
            }

            Divider()

            Button(role: .destructive) {
                wordPendingDeletion = word
            } label: {
                Label(language.text(ko: "단어 삭제", en: "Delete Word"), systemImage: "trash")
            }
        }
    }

    private func toggleExpanded(_ id: UUID) {
        if expandedWordIDs.contains(id) {
            expandedWordIDs.remove(id)
        } else {
            expandedWordIDs.insert(id)
        }
    }

    // MARK: - Panel State

    @ViewBuilder
    private var recoverableErrorBanner: some View {
        if let errorMessage = vocabularyViewModel.errorMessage,
           !vocabularyViewModel.words.isEmpty {
            HStack(spacing: AppSpacing.small) {
                Label(errorMessage, systemImage: "exclamationmark.triangle")
                    .font(typography.supporting)
                    .foregroundStyle(theme.textSecondary)

                Spacer()

                IconButton(
                    "xmark",
                    help: language.text(ko: "오류 닫기", en: "Dismiss error"),
                    accessibilityLabel: language.text(ko: "단어장 오류 닫기", en: "Dismiss vocabulary error")
                ) {
                    vocabularyViewModel.clearError()
                }
            }
            .padding(.leading, AppSpacing.medium)
            .padding(.trailing, AppSpacing.small)
            .padding(.vertical, AppSpacing.small)
            .background(.regularMaterial)
            .transition(
                AppMotion.subtleTransition(
                    reduceMotion: accessibilityReduceMotion,
                    offset: 4
                )
            )
        }
    }

    @ViewBuilder
    private var panelStateOverlay: some View {
        switch panelPhase {
        case .loading:
            ProgressView(language.text(ko: "단어장 불러오는 중", en: "Loading vocabulary"))
                .transition(AppMotion.opacityTransition)
        case .error:
            if let errorMessage = vocabularyViewModel.errorMessage {
                EmptyState(
                    language.text(ko: "단어장을 불러오지 못했습니다", en: "Failed to Load Vocabulary"),
                    systemImage: "exclamationmark.triangle",
                    description: errorMessage
                ) {
                    Button(language.text(ko: "다시 시도", en: "Retry")) {
                        Task {
                            await vocabularyViewModel.loadWords()
                        }
                    }
                    .appButtonStyle(.primary)
                }
                .transition(AppMotion.opacityTransition)
            }
        case .empty:
            EmptyState(
                language.text(ko: "저장된 단어 없음", en: "No Saved Words"),
                systemImage: "character.book.closed",
                description: language.text(
                    ko: "번역 결과에서 단어를 클릭해 저장하세요.",
                    en: "Click any word in a translation to save it."
                )
            ) {
                Button(language.text(ko: "번역으로 이동", en: "Go to Translate")) {
                    onGoToTranslate?()
                }
                .appButtonStyle(.primary)
            }
            .transition(AppMotion.opacityTransition)
        case .noResults:
            EmptyState(
                language.text(ko: "검색 결과 없음", en: "No Matching Results"),
                systemImage: "magnifyingglass",
                description: language.text(
                    ko: "다른 검색어나 암기 필터로 다시 시도해 보세요.",
                    en: "Try another keyword or memorization filter."
                )
            )
            .transition(AppMotion.opacityTransition)
        case .hidden:
            EmptyView()
        }
    }

    private var panelPhase: VocabularyPanelPhase {
        VocabularyPanelPhase.resolve(
            isLoading: vocabularyViewModel.isLoading,
            hasItems: !vocabularyViewModel.words.isEmpty,
            hasError: vocabularyViewModel.errorMessage != nil,
            hasVisibleItems: !vocabularyViewModel.filteredWords.isEmpty
        )
    }

    private var wordDeletionConfirmationBinding: Binding<Bool> {
        Binding(
            get: {
                wordPendingDeletion != nil
            },
            set: { isPresented in
                if !isPresented {
                    wordPendingDeletion = nil
                }
            }
        )
    }
}

// MARK: - Preview

#Preview("Dark") {
    VocabularyPanelView(vocabularyViewModel: VocabularyViewModel())
        .frame(width: 360, height: 500)
        .withTheme()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    VocabularyPanelView(vocabularyViewModel: VocabularyViewModel())
        .frame(width: 360, height: 500)
        .withTheme()
        .preferredColorScheme(.light)
}
