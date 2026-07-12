//
//  VocabularyPanelView.swift
//  ELQ
//

import SwiftUI

struct VocabularyPanelView: View {
    // MARK: - Properties

    @Bindable var vocabularyViewModel: VocabularyViewModel

    internal init(vocabularyViewModel: VocabularyViewModel) {
        self.vocabularyViewModel = vocabularyViewModel
    }

    // MARK: - State

    @State private var wordPendingDeletion: VocabularyWord?
    @State private var showClearConfirmation = false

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
                            EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 12)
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
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(word.word)
                    .font(AppTypography.sectionTitle)
                    .foregroundStyle(.primary)

                Spacer()

                statusMenu(for: word)
            }

            if !word.meaning.isEmpty {
                Text(word.meaning)
                    .font(AppTypography.body)
                    .foregroundStyle(.primary)
                    .lineLimit(3)
            }

            Text(word.originalSentence)
                .font(AppTypography.supporting)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .italic()

            Text("\(word.sourceLanguage) → \(word.targetLanguage)")
                .font(AppTypography.metadata)
                .foregroundStyle(.tertiary)
        }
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

            Divider()

            Button(role: .destructive) {
                wordPendingDeletion = word
            } label: {
                Label("Delete Word", systemImage: "trash")
            }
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
        }
    }

    @ViewBuilder
    private var panelStateOverlay: some View {
        if vocabularyViewModel.isLoading && vocabularyViewModel.words.isEmpty {
            ProgressView("Loading Vocabulary")
        } else if let errorMessage = vocabularyViewModel.errorMessage,
                  vocabularyViewModel.words.isEmpty {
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
        } else if vocabularyViewModel.words.isEmpty {
            ContentUnavailableView(
                "No Saved Words",
                systemImage: "character.book.closed",
                description: Text("Save words from a translation to review them here.")
            )
        } else if vocabularyViewModel.filteredWords.isEmpty {
            ContentUnavailableView(
                "No Results",
                systemImage: "magnifyingglass",
                description: Text("Try a different search or memorization filter.")
            )
        }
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
