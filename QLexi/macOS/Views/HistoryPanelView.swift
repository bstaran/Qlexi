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
            Text(language.text(ko: "기록", en: "History"))
                .font(typography.workspaceTitle)
        } trailing: {
            HStack(spacing: AppSpacing.small) {
                TextField(
                    language.text(ko: "기록 검색", en: "Search history"),
                    text: $historyViewModel.searchText
                )
                    .textFieldStyle(.roundedBorder)
                    .frame(width: AppLayout.searchFieldWidth)
                    .accessibilityLabel(language.text(ko: "기록 검색", en: "Search history"))

                sortOrderPicker

                IconButton(
                    "trash",
                    help: language.text(ko: "모든 번역 기록 삭제", en: "Delete all translation history"),
                    accessibilityLabel: language.text(ko: "기록 비우기", en: "Clear History")
                ) {
                    showClearConfirmation = true
                }
                .disabled(historyViewModel.sessions.isEmpty)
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
            ForEach(groupedSessions) { group in
                Section {
                    ForEach(group.sessions) { session in
                        sessionRow(session)
                            .tag(session.id)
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
                    Text(group.title(in: language))
                        .font(typography.metadataStrong)
                        .foregroundStyle(theme.textSecondary)
                        .textCase(nil)
                        .padding(.top, AppSpacing.medium)
                        .padding(.bottom, AppSpacing.xSmall)
                }
            }
        }
        .listStyle(.inset)
        .tint(theme.brandPrimary)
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
        HistorySessionRow(
            session: session,
            isSelected: selectedSessionID == session.id,
            onSelect: {
                selectedSessionID = session.id
            },
            onToggleFavorite: {
                Task {
                    await historyViewModel.toggleFavorite(id: session.id)
                }
            }
        )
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

                IconButton(
                    "xmark",
                    help: language.text(ko: "오류 닫기", en: "Dismiss error"),
                    accessibilityLabel: language.text(ko: "기록 오류 닫기", en: "Dismiss history error")
                ) {
                    historyViewModel.clearError()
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
            ProgressView(language.text(ko: "기록 불러오는 중", en: "Loading history"))
                .transition(AppMotion.opacityTransition)
        case .error:
            if let errorMessage = historyViewModel.errorMessage {
                EmptyState(
                    language.text(ko: "기록을 불러오지 못했습니다", en: "Failed to Load History"),
                    systemImage: "exclamationmark.triangle",
                    description: errorMessage
                ) {
                    Button(language.text(ko: "다시 시도", en: "Retry")) {
                        Task {
                            await historyViewModel.loadSessions()
                        }
                    }
                    .appButtonStyle(.primary)
                }
                .transition(AppMotion.opacityTransition)
            }
        case .empty:
            EmptyState(
                language.text(ko: "번역 기록 없음", en: "No Translation History"),
                systemImage: "clock",
                description: language.text(
                    ko: "번역한 내용이 여기에 쌓입니다.",
                    en: "Your translated history will appear here."
                )
            )
            .transition(AppMotion.opacityTransition)
        case .noResults:
            EmptyState(
                language.text(ko: "검색 결과 없음", en: "No Matching Results"),
                systemImage: "magnifyingglass",
                description: language.text(
                    ko: "다른 검색어로 다시 시도해 보세요.",
                    en: "Try searching with a different keyword."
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

    private var groupedSessions: [HistoryDateGroup] {
        historyViewModel.groupedSessions(order: historySortOrder)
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
