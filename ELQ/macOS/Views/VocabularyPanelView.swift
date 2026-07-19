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
            Text("Vocabulary")
                .font(AppTypography.workspaceTitle)
        } trailing: {
            HStack(spacing: 8) {
                TextField("Search Vocabulary", text: $vocabularyViewModel.searchText)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 220)
                    .accessibilityLabel("Search Vocabulary")

                filterPicker

                Button(role: .destructive) {
                    showClearConfirmation = true
                } label: {
                    Image(systemName: "trash")
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.borderless)
                .disabled(vocabularyViewModel.words.isEmpty)
                .help("Delete all saved words")
                .accessibilityLabel("Clear Vocabulary")
            }
        }
    }

    // MARK: - Filter

    private var filterPicker: some View {
        Picker("Filter Vocabulary", selection: $vocabularyViewModel.filterStatus) {
            Text("All").tag(nil as MemorizationStatus?)

            ForEach(MemorizationStatus.allCases, id: \.self) { status in
                Text(status.displayName).tag(status as MemorizationStatus?)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .frame(width: 110)
        .help("Filter words by memorization status")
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
                .font(AppTypography.metadata)
                .foregroundStyle(.secondary)
                .textCase(nil)
            }
        }
        .listStyle(.inset)
    }

    // MARK: - Word Row

    private func wordRow(_ word: VocabularyWord) -> some View {
        let meaning = word.resolvedMeaning
        let usage = word.resolvedUsage
        let isExpanded = expandedWordIDs.contains(word.id)

        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Button {
                    toggleExpanded(word.id)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Image(systemName: "chevron.right")
                            .font(AppTypography.metadata)
                            .foregroundStyle(.tertiary)
                            .rotationEffect(.degrees(isExpanded ? 90 : 0))
                            .accessibilityHidden(true)

                        Text(word.word)
                            .font(AppTypography.sectionTitle)
                            .foregroundStyle(.primary)

                        if !meaning.isEmpty {
                            Text(meaning)
                                .font(AppTypography.body)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                        }

                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(word.word)
                .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
                .accessibilityHint("Show or hide sentence and usage")
                .help(isExpanded ? "Hide details" : "Show details")

                statusMenu(for: word)
            }

            if isExpanded {
                verbFormsRow(for: word)

                Text(word.originalSentence)
                    .font(AppTypography.supporting)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .italic()
                    .padding(.leading, Self.expandedContentLeading)

                if !usage.isEmpty {
                    Text(usage)
                        .font(AppTypography.supporting)
                        .foregroundStyle(.primary)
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
                    Label("Retranslate Sentence", systemImage: "arrow.triangle.2.circlepath")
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
            HStack(spacing: 8) {
                ForEach(segments, id: \.label) { segment in
                    HStack(spacing: 4) {
                        Text(segment.label)
                            .font(AppTypography.metadata)
                            .foregroundStyle(theme.primaryColor)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(theme.primaryColor.opacity(0.15))
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))

                        Text(segment.value)
                            .font(AppTypography.metadata)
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
                .font(AppTypography.control)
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
            HStack(spacing: 8) {
                Label(errorMessage, systemImage: "exclamationmark.triangle")
                    .font(AppTypography.supporting)
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    vocabularyViewModel.clearError()
                } label: {
                    Image(systemName: "xmark")
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.borderless)
                .help("Dismiss error")
                .accessibilityLabel("Dismiss vocabulary error")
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
            ProgressView("Loading Vocabulary")
                .transition(AppMotion.opacityTransition)
        case .error:
            if let errorMessage = vocabularyViewModel.errorMessage {
                ContentUnavailableView {
                    Label("Couldn’t Load Vocabulary", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button("Try Again") {
                        Task {
                            await vocabularyViewModel.loadWords()
                        }
                    }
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
            }
            .transition(AppMotion.opacityTransition)
        case .noResults:
            ContentUnavailableView(
                "No Results",
                systemImage: "magnifyingglass",
                description: Text("Try a different search or memorization filter.")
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
