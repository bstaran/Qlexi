//
//  VocabularyPanelView.swift
//  ELQ
//

import SwiftUI

struct VocabularyPanelView: View {
    // MARK: - Properties

    @Environment(\.theme) private var theme
    @Binding var isPresented: Bool
    @Bindable var vocabularyViewModel: VocabularyViewModel

    // MARK: - State

    @State private var hoveredWordId: UUID?

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: 28)

            headerView
            statisticsBadges
            filterSegment
            searchBar
            wordList
            bottomActionView
        }
        .background(
            ZStack {
                VisualEffectView(material: .hudWindow, blendingMode: .behindWindow)
                theme.glassPanelBackground
            }
        )
        .overlay(
            Rectangle()
                .fill(theme.borderColor)
                .frame(width: 1),
            alignment: .trailing
        )
        .onAppear {
            Task {
                await vocabularyViewModel.loadWords()
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: GlassRadius.small)
                        .fill(theme.primaryColor.opacity(0.2))
                        .frame(width: 32, height: 32)

                    Image(systemName: "character.book.closed")
                        .font(.system(size: 16))
                        .foregroundColor(theme.primaryColor)
                }

                Text("Vocabulary")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(theme.textPrimary)
                    .tracking(-0.5)
            }

            Spacer()

            Button(action: { isPresented = false }) {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(theme.textSecondary)
                    .frame(width: 32, height: 32)
                    .background(theme.buttonSecondaryBackground)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
        .padding(.top, 24)
    }

    // MARK: - Statistics Badges

    private var statisticsBadges: some View {
        HStack(spacing: 8) {
            statusBadge(label: "New", count: vocabularyViewModel.newCount, color: .blue)
            statusBadge(label: "Learning", count: vocabularyViewModel.learningCount, color: .orange)
            statusBadge(label: "Memorized", count: vocabularyViewModel.memorizedCount, color: .green)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private func statusBadge(label: String, count: Int, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color.opacity(0.7))
                .frame(width: 6, height: 6)
            Text("\(count)")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(theme.textPrimary)
            Text(label)
                .font(.system(size: 10))
                .foregroundColor(theme.textTertiary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(theme.buttonSecondaryBackground.opacity(0.5))
        .cornerRadius(GlassRadius.small)
    }

    // MARK: - Filter Segment

    private var filterSegment: some View {
        HStack(spacing: 4) {
            filterButton(label: "All", status: nil)
            filterButton(label: "New", status: .new)
            filterButton(label: "Learning", status: .learning)
            filterButton(label: "Memorized", status: .memorized)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 12)
    }

    private func filterButton(label: String, status: MemorizationStatus?) -> some View {
        let isSelected = vocabularyViewModel.filterStatus == status

        return Button(action: {
            vocabularyViewModel.filterStatus = status
        }) {
            Text(label)
                .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                .foregroundColor(isSelected ? theme.primaryColor : theme.textTertiary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? theme.primaryColor.opacity(0.15) : Color.clear)
                .cornerRadius(GlassRadius.small)
                .overlay(
                    RoundedRectangle(cornerRadius: GlassRadius.small)
                        .stroke(isSelected ? theme.primaryColor.opacity(0.3) : theme.borderColor.opacity(0.5), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16))
                .foregroundColor(theme.textPlaceholder)

            TextField("Search words...", text: $vocabularyViewModel.searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .foregroundColor(theme.textPrimary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(theme.buttonSecondaryBackground.opacity(0.5))
        .cornerRadius(GlassRadius.medium)
        .overlay(
            RoundedRectangle(cornerRadius: GlassRadius.medium)
                .stroke(theme.borderColor, lineWidth: 1)
        )
        .padding(.horizontal, 24)
        .padding(.bottom, 16)
    }

    // MARK: - Word List

    private var wordList: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                if vocabularyViewModel.filteredWords.isEmpty {
                    emptyState
                } else {
                    ForEach(vocabularyViewModel.filteredWords) { word in
                        wordCard(word)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "character.book.closed")
                .font(.system(size: 32))
                .foregroundColor(theme.textPlaceholder)

            Text("No words saved yet")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(theme.textSecondary)

            Text("Click on words in the translation to save them")
                .font(.system(size: 12))
                .foregroundColor(theme.textPlaceholder)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 40)
        .frame(maxWidth: .infinity)
    }

    // MARK: - Word Card

    private func wordCard(_ word: VocabularyWord) -> some View {
        let isHovered = hoveredWordId == word.id

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: word.status.iconName)
                        .font(.system(size: 10))
                        .foregroundColor(statusColor(word.status))

                    Text(word.word)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(theme.textPrimary)
                }

                Spacer()

                if isHovered {
                    HStack(spacing: 4) {
                        Button(action: {
                            Task { await vocabularyViewModel.toggleStatus(for: word) }
                        }) {
                            Image(systemName: word.status.next.iconName)
                                .font(.system(size: 12))
                                .foregroundColor(theme.textSecondary)
                                .frame(width: 28, height: 28)
                                .background(theme.windowBackground.opacity(0.8))
                                .cornerRadius(GlassRadius.small)
                        }
                        .buttonStyle(.plain)
                        .help("Mark as \(word.status.next.displayName)")

                        Button(action: {
                            Task { await vocabularyViewModel.deleteWord(id: word.id) }
                        }) {
                            Image(systemName: "trash")
                                .font(.system(size: 12))
                                .foregroundColor(.red.opacity(0.7))
                                .frame(width: 28, height: 28)
                                .background(theme.windowBackground.opacity(0.8))
                                .cornerRadius(GlassRadius.small)
                        }
                        .buttonStyle(.plain)
                        .help("Delete")
                    }
                    .transition(.opacity)
                }
            }

            if !word.meaning.isEmpty {
                Text(word.meaning)
                    .font(.system(size: 13))
                    .foregroundColor(theme.textSecondary)
                    .lineLimit(3)
            }

            Text(word.originalSentence)
                .font(.system(size: 11))
                .foregroundColor(theme.textPlaceholder)
                .lineLimit(2)
                .italic()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: GlassRadius.medium)
                .fill(isHovered ? theme.buttonSecondaryHover : theme.buttonSecondaryBackground.opacity(0.5))
        )
        .overlay(
            RoundedRectangle(cornerRadius: GlassRadius.medium)
                .stroke(isHovered ? theme.borderColorHover : theme.borderColor.opacity(0.5), lineWidth: 1)
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                hoveredWordId = hovering ? word.id : nil
            }
        }
    }

    private func statusColor(_ status: MemorizationStatus) -> Color {
        switch status {
        case .new: return .blue
        case .learning: return .orange
        case .memorized: return .green
        }
    }

    // MARK: - Bottom Action

    private var bottomActionView: some View {
        VStack {
            Button(action: {
                Task { await vocabularyViewModel.deleteAllWords() }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "trash")
                        .font(.system(size: 16))
                    Text("Clear all words")
                        .font(.system(size: 14, weight: .medium))
                }
                .foregroundColor(theme.textPlaceholder)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.clear)
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(vocabularyViewModel.words.isEmpty)
        }
        .padding(16)
        .background(theme.footerBackground)
        .overlay(
            Rectangle()
                .fill(theme.borderColor)
                .frame(height: 1),
            alignment: .top
        )
    }
}
