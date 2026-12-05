//
//  VocabularyPanelView.swift
//  ELQ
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

            wordList
                .safeAreaInset(edge: .top, spacing: 0) { recoverableErrorBanner }
                .overlay {
                    panelStateOverlay
                }
        }
        .alert("Clear Vocabulary", isPresented: $showClearConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Clear All", role: .destructive) {
                Task {
                    await vocabularyViewModel.deleteAllWords()
                }
            }
        } message: {
            Text("All saved words will be deleted. This action cannot be undone.")
        }
        .confirmationDialog(
            "Delete Word?",
            isPresented: wordDeletionConfirmationBinding,
            presenting: wordPendingDeletion
        ) { word in
            Button("Delete Word", role: .destructive) {
                wordPendingDeletion = nil
                Task {
                    await vocabularyViewModel.deleteWord(id: word.id)
                }
            }
            Button("Cancel", role: .cancel) {
                wordPendingDeletion = nil
            }
        } message: { word in
            Text("\(word.word) will be permanently removed from your vocabulary.")
        }
    }

    // MARK: - Header

    private var vocabularyHeader: some View {
        WorkspaceHeader(height: MainPopoverView.Layout.workspaceHeaderHeight) {
            Text("단어장")
                .font(typography.workspaceTitle)
        } trailing: {
            HStack(spacing: AppSpacing.small) {
                TextField("단어 검색", text: $vocabularyViewModel.searchText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 220)
                    .accessibilityLabel("단어 검색")

                filterPicker

                Button(role: .destructive) {
                    showClearConfirmation = true
                } label: {
                    Image(systemName: "trash")
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.borderless)
                .disabled(vocabularyViewModel.words.isEmpty)
                .help("저장된 단어 모두 삭제")
                .accessibilityLabel("단어장 비우기")
            }
        }
    }

    // MARK: - Filter

    private var filterPicker: some View {
        Picker("단어 필터", selection: $vocabularyViewModel.filterStatus) {
            Text("전체").tag(nil as MemorizationStatus?)

            ForEach(MemorizationStatus.allCases, id: \.self) { status in
                Text(status.displayName).tag(status as MemorizationStatus?)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .frame(width: 110)
        .help("암기 상태로 필터")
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
                    "New \(vocabularyViewModel.newCount) · "
                        + "Learning \(vocabularyViewModel.learningCount) · "
                        + "Memorized \(vocabularyViewModel.memorizedCount)"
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
                .accessibilityValue(isExpanded ? "펼침" : "접힘")
                .accessibilityHint("문장과 용법 보기/숨기기")
                .help(isExpanded ? "상세 숨기기" : "상세 보기")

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
                    "Mark as \(word.status.next.displayName)",
                    systemImage: word.status.next.iconName
                )
            }

            if !word.originalSentence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button {
                    onRetranslate?(word.originalSentence)
                } label: {
                    Label("문장 다시 번역", systemImage: "arrow.triangle.2.circlepath")
                }
            }

            Divider()

            Button(role: .destructive) {
                wordPendingDeletion = word
            } label: {
                Label("Delete Word", systemImage: "trash")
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
                            .foregroundStyle(theme.brandPrimary)
                            .padding(.horizontal, AppSpacing.xSmall)
                            .padding(.vertical, 2)
                            .background(theme.brandPrimaryMuted)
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
                    "Mark as \(word.status.next.displayName)",
                    systemImage: word.status.next.iconName
                )
            }
        } label: {
            Label(word.status.displayName, systemImage: word.status.iconName)
                .font(typography.control)
                .foregroundStyle(statusColor(word.status))
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help("Change memorization status")
    }

    private func statusColor(_ status: MemorizationStatus) -> Color {
        switch status {
        case .new: return .blue
        case .learning: return .orange
        case .memorized: return .green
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
                .help("오류 닫기")
                .accessibilityLabel("단어장 오류 닫기")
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
            ProgressView("단어장 불러오는 중")
                .tint(theme.brandPrimary)
                .transition(AppMotion.opacityTransition)
        case .error:
            if let errorMessage = vocabularyViewModel.errorMessage {
                ContentUnavailableView {
                    Label("단어장을 불러오지 못했습니다", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button("다시 시도") {
                        Task {
                            await vocabularyViewModel.loadWords()
                        }
                    }
                    .tint(theme.brandPrimary)
                }
                .transition(AppMotion.opacityTransition)
            }
        case .empty:
            ContentUnavailableView {
                Label("저장된 단어 없음", systemImage: "character.book.closed")
            } description: {
                Text("번역 결과에서 단어를 클릭해 저장")
            } actions: {
                Button("번역으로 이동") {
                    onGoToTranslate?()
                }
                .tint(theme.brandPrimary)
            }
            .background(theme.brandTintSurface)
            .transition(AppMotion.opacityTransition)
        case .noResults:
            ContentUnavailableView(
                "검색 결과 없음",
                systemImage: "magnifyingglass",
                description: Text("다른 검색어나 암기 필터로 다시 시도해 보세요.")
            )
            .background(theme.brandTintSurface)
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
