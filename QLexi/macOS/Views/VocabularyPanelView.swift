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
        onRetranslate: ((String) -> Void)? = nil
    ) {
        self.vocabularyViewModel = vocabularyViewModel
        self.onGoToTranslate = onGoToTranslate
        self.onRetranslate = onRetranslate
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
            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.xSmall + 2) {
                Text(language.text(ko: "단어장", en: "Vocabulary"))
                    .font(typography.workspaceTitle)
                    .foregroundStyle(theme.textPrimary)

                if !vocabularyViewModel.isLoading {
                    Text("\(vocabularyViewModel.filteredWords.count)")
                        .font(typography.metadata.monospacedDigit())
                        .foregroundStyle(theme.textSecondary)
                }
            }
        } trailing: {
            WorkspaceHeaderSearchContainer(
                hasText: !vocabularyViewModel.searchText.isEmpty,
                clearHelp: language.text(ko: "검색어 지우기", en: "Clear search"),
                onClear: { vocabularyViewModel.searchText = "" }
            ) {
                TextField(
                    language.text(ko: "단어 검색", en: "Search words"),
                    text: $vocabularyViewModel.searchText
                )
                .accessibilityLabel(language.text(ko: "단어 검색", en: "Search words"))
            }

            filterPicker

            Button(role: .destructive) {
                showClearConfirmation = true
            } label: {
                WorkspaceHeaderToolbarChipLabel(
                    isDestructive: true,
                    isDisabled: vocabularyViewModel.words.isEmpty
                ) {
                    Image(systemName: "trash")
                        .font(typography.control)
                }
            }
            .buttonStyle(.borderless)
            .disabled(vocabularyViewModel.words.isEmpty)
            .help(language.text(ko: "저장된 단어 모두 삭제", en: "Delete all saved words"))
            .accessibilityLabel(language.text(ko: "단어장 비우기", en: "Clear vocabulary"))
        }
    }

    // MARK: - Filter

    private var filterPicker: some View {
        Menu {
            Picker(language.text(ko: "단어 필터", en: "Filter words"), selection: $vocabularyViewModel.filterStatus) {
                Text(language.text(ko: "전체", en: "All")).tag(nil as MemorizationStatus?)

                ForEach(MemorizationStatus.allCases, id: \.self) { status in
                    Text(status.displayName(in: language)).tag(status as MemorizationStatus?)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } label: {
            WorkspaceHeaderToolbarChipLabel(isActive: vocabularyViewModel.filterStatus != nil) {
                HStack(spacing: AppSpacing.xSmall) {
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(typography.metadata)
                    Text(currentFilterLabel)
                        .font(typography.control)
                        .lineLimit(1)
                }
            }
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help(language.text(ko: "암기 상태로 필터", en: "Filter by memorization status"))
        .accessibilityLabel(language.text(ko: "단어 필터", en: "Filter words"))
        .accessibilityValue(currentFilterLabel)
    }

    private var currentFilterLabel: String {
        vocabularyViewModel.filterStatus?.displayName(in: language)
            ?? language.text(ko: "전체", en: "All")
    }

    // MARK: - Word List

    private var wordList: some View {
        List {
            Section {
                ForEach(vocabularyViewModel.filteredWords) { word in
                    wordRow(word)
                        .listRowInsets(
                            EdgeInsets(
                                top: AppSpacing.small,
                                leading: AppSpacing.large,
                                bottom: AppSpacing.small,
                                trailing: AppSpacing.medium
                            )
                        )
                }
            } header: {
                Text(
                    language.text(
                        ko: "새 단어 \(vocabularyViewModel.newCount), "
                            + "학습 중 \(vocabularyViewModel.learningCount), "
                            + "암기 완료 \(vocabularyViewModel.memorizedCount)",
                        en: "New \(vocabularyViewModel.newCount), "
                            + "Learning \(vocabularyViewModel.learningCount), "
                            + "Memorized \(vocabularyViewModel.memorizedCount)"
                    )
                )
                .font(typography.metadata)
                .foregroundStyle(theme.textSecondary)
                .textCase(nil)
            }
        }
        .listStyle(.inset)
        .tint(theme.brandPrimary)
    }

    // MARK: - Word Row

    private func wordRow(_ word: VocabularyWord) -> some View {
        let meaning = word.resolvedMeaning
        let usage = word.resolvedUsage
        let isExpanded = expandedWordIDs.contains(word.id)

        return VStack(alignment: .leading, spacing: AppSpacing.small) {
            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.small) {
                Button {
                    toggleExpanded(word.id)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: AppSpacing.small) {
                        Image(systemName: "chevron.right")
                            .font(typography.metadata)
                            .foregroundStyle(theme.textTertiary)
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                            .accessibilityHidden(true)

                        Text(word.word)
                            .font(typography.sectionTitle)
                            .foregroundStyle(theme.textPrimary)

                        if !meaning.isEmpty {
                            Text(meaning)
                                .font(typography.body)
                                .foregroundStyle(theme.textSecondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }

                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(word.word)
                .accessibilityValue(
                    isExpanded
                        ? language.text(ko: "펼침", en: "Expanded")
                        : language.text(ko: "접힘", en: "Collapsed")
                )
                .accessibilityHint(
                    language.text(
                        ko: "문장과 용법 보기/숨기기",
                        en: "Show or hide example sentence and usage"
                    )
                )
                .help(
                    isExpanded
                        ? language.text(ko: "상세 숨기기", en: "Hide details")
                        : language.text(ko: "상세 보기", en: "Show details")
                )

                statusMenu(for: word)
            }

            if isExpanded {
                verbFormsRow(for: word)

                Text(word.originalSentence)
                    .font(typography.supporting)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(2)
                    .italic()
                    .padding(.leading, Self.expandedContentLeading)

                if !usage.isEmpty {
                    Text(usage)
                        .font(typography.supporting)
                        .foregroundStyle(theme.textPrimary)
                        .lineLimit(3)
                        .padding(.leading, Self.expandedContentLeading)
                }
            }
        }
        .animation(
            accessibilityReduceMotion ? nil : AppMotion.stateChangeAnimation,
            value: isExpanded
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

    private static let expandedContentLeading: CGFloat = 22

    @ViewBuilder
    private func verbFormsRow(for word: VocabularyWord) -> some View {
        if let segments = VocabularyVerbFormsDisplay.segments(
            word: word.word,
            baseForm: word.baseForm,
            forms: word.forms
        ) {
            HStack(spacing: AppSpacing.small) {
                ForEach(segments, id: \.label) { segment in
                    HStack(spacing: AppSpacing.xSmall) {
                        Text(segment.label)
                            .font(typography.metadata)
                            .foregroundStyle(theme.textSecondary)
                            .padding(.horizontal, AppSpacing.xSmall)
                            .padding(.vertical, 2)
                            .background(theme.hoverOverlay)
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))

                        Text(segment.value)
                            .font(typography.metadata)
                            .foregroundStyle(theme.textPrimary)
                            .lineLimit(1)
                    }
                    .fixedSize()
                }
            }
            .padding(.leading, Self.expandedContentLeading)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                segments.map { "\($0.label) \($0.value)" }.joined(separator: ", ")
            )
        }
    }

    private func toggleExpanded(_ id: UUID) {
        if expandedWordIDs.contains(id) {
            expandedWordIDs.remove(id)
        } else {
            expandedWordIDs.insert(id)
        }
    }

    private func statusMenu(for word: VocabularyWord) -> some View {
        Menu {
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
        } label: {
            Label(word.status.displayName(in: language), systemImage: word.status.iconName)
                .font(typography.control)
                .foregroundStyle(statusColor(word.status))
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help(language.text(ko: "암기 상태 변경", en: "Change memorization status"))
    }

    private func statusColor(_ status: MemorizationStatus) -> Color {
        switch status {
        case .new: return theme.statusInfo
        case .learning: return theme.statusWarning
        case .memorized: return theme.statusSuccess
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

                Button {
                    vocabularyViewModel.clearError()
                } label: {
                    Image(systemName: "xmark")
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.borderless)
                .help(language.text(ko: "오류 닫기", en: "Dismiss error"))
                .accessibilityLabel(language.text(ko: "단어장 오류 닫기", en: "Dismiss vocabulary error"))
            }
            .padding(.leading, 12)
            .padding(.trailing, 6)
            .padding(.vertical, 6)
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
                ContentUnavailableView {
                    Label(
                        language.text(ko: "단어장을 불러오지 못했습니다", en: "Failed to Load Vocabulary"),
                        systemImage: "exclamationmark.triangle"
                    )
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button(language.text(ko: "다시 시도", en: "Retry")) {
                        Task {
                            await vocabularyViewModel.loadWords()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.brandPrimary)
                }
                .transition(AppMotion.opacityTransition)
            }
        case .empty:
            ContentUnavailableView {
                Label(
                    language.text(ko: "저장된 단어 없음", en: "No Saved Words"),
                    systemImage: "character.book.closed"
                )
            } description: {
                Text(
                    language.text(
                        ko: "번역 결과에서 단어를 클릭해 저장하세요.",
                        en: "Click any word in a translation to save it."
                    )
                )
            } actions: {
                Button(language.text(ko: "번역으로 이동", en: "Go to Translate")) {
                    onGoToTranslate?()
                }
                .buttonStyle(.borderedProminent)
                .tint(theme.brandPrimary)
            }
            .transition(AppMotion.opacityTransition)
        case .noResults:
            ContentUnavailableView(
                language.text(ko: "검색 결과 없음", en: "No Matching Words"),
                systemImage: "magnifyingglass",
                description: Text(
                    language.text(
                        ko: "다른 검색어나 암기 필터로 다시 시도해 보세요.",
                        en: "Try another keyword or memorization filter."
                    )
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
