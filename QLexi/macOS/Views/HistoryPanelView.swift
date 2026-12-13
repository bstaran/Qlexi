//
//  HistoryPanelView.swift
//  QLexi
//
//  Created on 2026-01-21.
//

import SwiftUI

internal enum HistoryPanelPhase: Equatable {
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
    ) -> HistoryPanelPhase {
        if isLoading && !hasItems { return .loading }
        if hasError && !hasItems { return .error }
        if !hasItems { return .empty }
        if !hasVisibleItems { return .noResults }
        return .hidden
    }
}

struct HistoryPanelView: View {
    // MARK: - Properties

    @Bindable var historyViewModel: HistoryViewModel
    let onSelectSession: (TranslationSession) -> Void

    @Environment(\.theme) private var theme
    @Environment(\.typography) private var typography
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var accessibilityReduceMotion

    internal init(
        historyViewModel: HistoryViewModel,
        onSelectSession: @escaping (TranslationSession) -> Void
    ) {
        self.historyViewModel = historyViewModel
        self.onSelectSession = onSelectSession
    }

    // MARK: - State

    @State private var selectedSessionID: UUID?
    @State private var sessionPendingDeletion: TranslationSession?
    @State private var showClearConfirmation = false
    @AppStorage("historySortOrder") private var historySortOrderRaw =
        HistorySortOrder.newest.rawValue

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            historyHeader

            ContentStage {
                sessionList
                    .safeAreaInset(edge: .top, spacing: 0) { recoverableErrorBanner }
                    .overlay {
                        panelStateOverlay
                    }
            }
        }
        .task {
            await historyViewModel.loadSessions()
        }
        .alert(
            language.text(ko: "모든 기록 삭제", en: "Clear All History"),
            isPresented: $showClearConfirmation
        ) {
            Button(language.text(ko: "취소", en: "Cancel"), role: .cancel) {}
            Button(language.text(ko: "모두 삭제", en: "Clear All"), role: .destructive) {
                Task { await historyViewModel.deleteAllSessions() }
            }
        } message: {
            Text(
                language.text(
                    ko: "모든 번역 기록이 삭제됩니다. 이 작업은 되돌릴 수 없습니다.",
                    en: "All translation history will be deleted. This action cannot be undone."
                )
            )
        }
        .confirmationDialog(
            language.text(ko: "번역 기록을 삭제할까요?", en: "Delete Translation?"),
            isPresented: sessionDeletionConfirmationBinding,
            presenting: sessionPendingDeletion
        ) { session in
            Button(language.text(ko: "기록 삭제", en: "Delete Translation"), role: .destructive) {
                sessionPendingDeletion = nil
                Task {
                    await historyViewModel.deleteSession(id: session.id)
                }
            }
            Button(language.text(ko: "취소", en: "Cancel"), role: .cancel) {
                sessionPendingDeletion = nil
            }
        } message: { _ in
            Text(
                language.text(
                    ko: "이 번역 기록이 영구적으로 삭제됩니다.",
                    en: "This translation will be permanently removed from your history."
                )
            )
        }
    }

    // MARK: - Header

    private var historyHeader: some View {
        WorkspaceHeader(height: MainPopoverView.Layout.workspaceHeaderHeight) {
            HStack(spacing: AppSpacing.xSmall) {
                Text(language.text(ko: "기록", en: "History"))
                    .font(typography.workspaceTitle)

                Text("\(historyViewModel.sessions.count)")
                    .font(typography.metadata)
                    .foregroundStyle(theme.textSecondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                language.text(
                    ko: "기록 \(historyViewModel.sessions.count)",
                    en: "History \(historyViewModel.sessions.count)"
                )
            )
        } trailing: {
            HStack(spacing: AppSpacing.xSmall / 2) {
                TextField(
                    language.text(ko: "기록 검색", en: "Search history"),
                    text: $historyViewModel.searchText
                )
                    .liquidGlassSearchField()
                    .frame(width: 220)
                    .accessibilityLabel(language.text(ko: "기록 검색", en: "Search history"))

                sortOrderPicker

                Button(role: .destructive) {
                    showClearConfirmation = true
                } label: {
                    Image(systemName: "trash")
                        .frame(width: 28, height: 24)
                }
                .buttonStyle(.borderless)
                .foregroundStyle(theme.deleteAction)
                .disabled(historyViewModel.sessions.isEmpty)
                .help(language.text(ko: "모든 번역 기록 삭제", en: "Delete all translation history"))
                .accessibilityLabel(language.text(ko: "기록 비우기", en: "Clear History"))
            }
        }
    }

    private var sortOrderPicker: some View {
        Picker(language.text(ko: "기록 정렬", en: "Sort History"), selection: historySortOrderBinding) {
            ForEach(HistorySortOrder.allCases) { order in
                Text(order.displayName(in: language)).tag(order.rawValue)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .frame(width: 110)
        .help(language.text(ko: "번역 기록 정렬", en: "Sort translation history"))
    }

    // MARK: - Session List

    private var sessionList: some View {
        List(selection: $selectedSessionID) {
            ForEach(displayedSessions) { session in
                sessionRow(session)
                    .tag(session.id)
                    .listRowInsets(
                        EdgeInsets(
                            top: AppSpacing.small,
                            leading: AppSpacing.large,
                            bottom: AppSpacing.small,
                            trailing: AppSpacing.medium
                        )
                    )
            }
        }
        .listStyle(.inset)
        .onChange(of: selectedSessionID) { _, id in
            guard let id,
                  let session = displayedSessions.first(where: { $0.id == id }) else {
                return
            }

            selectedSessionID = nil
            onSelectSession(session)
        }
    }

    // MARK: - Session Row

    private func sessionRow(_ session: TranslationSession) -> some View {
        let rawUserMessage = session.messages.first { $0.role == .user }?.content ?? ""
        let rawAssistantMessage = session.messages.first { $0.role == .assistant }?.content ?? ""
        let userMessage = rawUserMessage.isEmpty ? session.title : rawUserMessage
        let assistantMessage = rawAssistantMessage.isEmpty
            ? language.text(ko: "번역 결과 없음", en: "No translation available")
            : rawAssistantMessage

        return HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(userMessage)
                    .font(typography.sectionTitle)
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                if !rawAssistantMessage.isEmpty {
                    Text(rawAssistantMessage)
                        .font(typography.body)
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(2)
                }

                sessionMetadata(for: session)
            }
            .contentShape(Rectangle())
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                language.text(
                    ko: "원문: \(userMessage). 번역: \(assistantMessage)",
                    en: "Original: \(userMessage). Translation: \(assistantMessage)"
                )
            )
            .accessibilityHint(
                language.text(
                    ko: "번역 화면에서 이 기록을 불러옵니다",
                    en: "Loads this translation in the Translate workspace"
                )
            )
            .accessibilityAction {
                selectedSessionID = session.id
            }

            favoriteButton(for: session)
        }
        .contextMenu {
            Button {
                Task {
                    await historyViewModel.toggleFavorite(id: session.id)
                }
            } label: {
                Label(
                    session.isFavorite
                        ? language.text(ko: "즐겨찾기 해제", en: "Remove from Favorites")
                        : language.text(ko: "즐겨찾기 추가", en: "Add to Favorites"),
                    systemImage: session.isFavorite ? "star.slash" : "star"
                )
            }

            Divider()

            Button(role: .destructive) {
                sessionPendingDeletion = session
            } label: {
                Label(language.text(ko: "기록 삭제", en: "Delete Translation"), systemImage: "trash")
            }
        }
    }

    private func sessionMetadata(for session: TranslationSession) -> some View {
        HStack(spacing: AppSpacing.small) {
            Text("\(session.sourceLanguage) → \(session.targetLanguage)")
                .font(typography.supporting)
                .foregroundStyle(theme.textSecondary)

            Text(formatDate(session.createdAt))
                .font(typography.metadata)
                .foregroundStyle(theme.textTertiary)
        }
    }

    private func favoriteButton(for session: TranslationSession) -> some View {
        Button {
            Task {
                await historyViewModel.toggleFavorite(id: session.id)
            }
        } label: {
            Image(systemName: session.isFavorite ? "star.fill" : "star")
                .foregroundStyle(session.isFavorite ? theme.statusWarning : theme.textSecondary)
                .frame(width: 28, height: 28)
        }
        .buttonStyle(.borderless)
        .help(
            session.isFavorite
                ? language.text(ko: "즐겨찾기 해제", en: "Remove from favorites")
                : language.text(ko: "즐겨찾기", en: "Add to favorites")
        )
        .accessibilityLabel(
            session.isFavorite
                ? language.text(ko: "즐겨찾기 해제", en: "Remove from favorites")
                : language.text(ko: "즐겨찾기", en: "Add to favorites")
        )
    }

    // MARK: - Panel State

    @ViewBuilder
    private var recoverableErrorBanner: some View {
        if let errorMessage = historyViewModel.errorMessage,
           !historyViewModel.sessions.isEmpty {
            HStack(spacing: AppSpacing.small) {
                Label(errorMessage, systemImage: "exclamationmark.triangle")
                    .font(typography.supporting)
                    .foregroundStyle(theme.textSecondary)

                Spacer()

                Button {
                    historyViewModel.clearError()
                } label: {
                    Image(systemName: "xmark")
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(language.text(ko: "기록 오류 닫기", en: "Dismiss history error"))
            }
            .padding(.leading, 12)
            .padding(.trailing, 6)
            .padding(.vertical, 6)
            .liquidGlassPanel(
                cornerRadius: AppSpacing.small,
                fallbackFill: theme.glassPanelBackground.opacity(0.82),
                showsShadow: false
            )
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
            ProgressView(language.text(ko: "기록 불러오는 중", en: "Loading history"))
                .transition(AppMotion.opacityTransition)
        case .error:
            if let errorMessage = historyViewModel.errorMessage {
                ContentUnavailableView {
                    Label(
                        language.text(ko: "기록을 불러오지 못했습니다", en: "Failed to Load History"),
                        systemImage: "exclamationmark.triangle"
                    )
                } description: {
                    Text(errorMessage)
                } actions: {
                    Button(language.text(ko: "다시 시도", en: "Retry")) {
                        Task {
                            await historyViewModel.loadSessions()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.brandPrimary)
                }
                .transition(AppMotion.opacityTransition)
            }
        case .empty:
            ContentUnavailableView(
                language.text(ko: "번역 기록 없음", en: "No Translation History"),
                systemImage: "clock",
                description: Text(
                    language.text(
                        ko: "번역한 내용이 여기에 쌓입니다.",
                        en: "Your translated history will appear here."
                    )
                )
            )
            .transition(AppMotion.opacityTransition)
        case .noResults:
            ContentUnavailableView(
                language.text(ko: "검색 결과 없음", en: "No Matching Results"),
                systemImage: "magnifyingglass",
                description: Text(
                    language.text(
                        ko: "다른 검색어로 다시 시도해 보세요.",
                        en: "Try searching with a different keyword."
                    )
                )
            )
            .transition(AppMotion.opacityTransition)
        case .hidden:
            EmptyView()
        }
    }

    private var panelPhase: HistoryPanelPhase {
        HistoryPanelPhase.resolve(
            isLoading: historyViewModel.isLoading,
            hasItems: !historyViewModel.sessions.isEmpty,
            hasError: historyViewModel.errorMessage != nil,
            hasVisibleItems: !displayedSessions.isEmpty
        )
    }

    // MARK: - Helper Methods

    private var displayedSessions: [TranslationSession] {
        historyViewModel.sortedSessions(order: historySortOrder)
    }

    private var historySortOrder: HistorySortOrder {
        HistorySortOrder(rawValue: historySortOrderRaw) ?? .newest
    }

    private var historySortOrderBinding: Binding<String> {
        Binding(
            get: {
                historySortOrder.rawValue
            },
            set: { newValue in
                historySortOrderRaw = HistorySortOrder(rawValue: newValue)?.rawValue
                    ?? HistorySortOrder.newest.rawValue
            }
        )
    }

    private var sessionDeletionConfirmationBinding: Binding<Bool> {
        Binding(
            get: {
                sessionPendingDeletion != nil
            },
            set: { isPresented in
                if !isPresented {
                    sessionPendingDeletion = nil
                }
            }
        )
    }

    private func formatDate(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            return formatter.string(from: date)
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            return formatter.string(from: date)
        }
    }
}

#Preview("Dark") {
    HistoryPanelView(historyViewModel: HistoryViewModel()) { _ in }
    .frame(width: 400, height: 600)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    HistoryPanelView(historyViewModel: HistoryViewModel()) { _ in }
    .frame(width: 400, height: 600)
    .withTheme()
    .preferredColorScheme(.light)
}
