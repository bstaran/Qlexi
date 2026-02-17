//
//  HistoryPanelView.swift
//  ELQ
//
//  Created on 2026-01-21.
//

import SwiftUI

struct HistoryPanelView: View {
    // MARK: - Properties

    @Environment(\.theme) private var theme
    @Bindable var historyViewModel: HistoryViewModel
    let onSelectSession: (TranslationSession) -> Void

    // MARK: - State

    @State private var hoveredSessionId: UUID?
    @State private var hoveredStarId: UUID?
    @State private var hoveredDeleteId: UUID?
    @State private var activeHeaderTitle: String?
    @State private var showClearConfirmation = false

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            searchBar
            sessionList
            bottomActionView
        }
        .onAppear {
            Task {
                await historyViewModel.loadSessions()
            }
        }
        .alert("Clear All History", isPresented: $showClearConfirmation) {
            Button("Cancel", role: .cancel) {}
            Button("Clear All", role: .destructive) {
                Task { await historyViewModel.deleteAllSessions() }
            }
        } message: {
            Text("All translation history will be deleted. This action cannot be undone.")
        }
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14))
                .foregroundColor(theme.textTertiary)

            TextField("Search history...", text: $historyViewModel.searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 14))
                .foregroundColor(theme.textPrimary)
        }
        .padding(.vertical, 10)
        .padding(.leading, 12)
        .padding(.trailing, 16)
        .background(Color.white.opacity(0.03))
        .cornerRadius(GlassRadius.medium)
        .overlay(
            RoundedRectangle(cornerRadius: GlassRadius.medium)
                .stroke(Color.white.opacity(0.10), lineWidth: 1)
        )
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    // MARK: - Session List

    private var sessionList: some View {
        let groups = historyViewModel.groupedSessions
        let displayedHeaderTitle = activeHeaderTitle ?? groups.first?.key

        return VStack(spacing: 0) {
            if let displayedHeaderTitle {
                pinnedHeaderView(displayedHeaderTitle)
                    .padding(.horizontal, 16)
            }

            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(groups.enumerated()), id: \.element.key) { index, group in
                        if index != 0 {
                            groupBoundaryHeader(group.key)
                        }

                        ForEach(group.sessions) { session in
                            sessionItemCard(session)
                                .padding(.bottom, 8)
                                .background(
                                    GeometryReader { proxy in
                                        Color.clear.preference(
                                            key: VisibleSessionPositionPreferenceKey.self,
                                            value: [
                                                session.id: VisibleSessionPosition(
                                                    id: session.id,
                                                    groupKey: group.key,
                                                    minY: proxy.frame(in: .named(HistoryScrollCoordinateSpace.name)).minY
                                                )
                                            ]
                                        )
                                    }
                                )
                        }
                    }
                }
                .padding(.top, 8)
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
                .background(OverlayScrollBarStyler())
            }
            .coordinateSpace(name: HistoryScrollCoordinateSpace.name)
            .onPreferenceChange(VisibleSessionPositionPreferenceKey.self) { positionsByID in
                updateActiveHeader(using: positionsByID)
            }
        }
        .onAppear {
            syncActiveHeader()
        }
        .onChange(of: historyViewModel.groupedSessions.map { $0.key }) { _, _ in
            syncActiveHeader()
        }
    }

    // MARK: - Header

    private func pinnedHeaderView(_ title: String) -> some View {
        headerLabel(title)
    }

    private func groupBoundaryHeader(_ title: String) -> some View {
        headerLabel(title)
    }

    private func headerLabel(_ title: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(theme.textTertiary.opacity(0.6))
                .textCase(.uppercase)
                .tracking(1.0)

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    // MARK: - Header Sync

    private func syncActiveHeader() {
        activeHeaderTitle = historyViewModel.groupedSessions.first?.key
    }

    private func updateActiveHeader(using positionsByID: [UUID: VisibleSessionPosition]) {
        let groups = historyViewModel.groupedSessions
        guard let firstKey = groups.first?.key else {
            activeHeaderTitle = nil
            return
        }

        guard !positionsByID.isEmpty else {
            if activeHeaderTitle == nil {
                activeHeaderTitle = firstKey
            }
            return
        }

        let validGroupKeys = Set(groups.map(\.key))
        let visibleSessions = positionsByID.values.filter { validGroupKeys.contains($0.groupKey) }

        guard !visibleSessions.isEmpty else {
            if activeHeaderTitle == nil {
                activeHeaderTitle = firstKey
            }
            return
        }

        let nextHeaderTitle: String
        if let closestPassedSession = visibleSessions
            .filter({ $0.minY <= 0 })
            .max(by: { $0.minY < $1.minY }) {
            nextHeaderTitle = closestPassedSession.groupKey
        } else if let nearestVisibleSession = visibleSessions.min(by: { $0.minY < $1.minY }) {
            nextHeaderTitle = nearestVisibleSession.groupKey
        } else {
            nextHeaderTitle = firstKey
        }

        if activeHeaderTitle != nextHeaderTitle {
            activeHeaderTitle = nextHeaderTitle
        }
    }

    // MARK: - Session Item Card

    private func sessionItemCard(_ session: TranslationSession) -> some View {
        let isHovered = hoveredSessionId == session.id

        let userMessage = session.messages.first(where: { $0.role == .user })?.content ?? ""
        let assistantMessage = session.messages.first(where: { $0.role == .assistant })?.content ?? ""

        return Button(action: {
            onSelectSession(session)
        }) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    HStack(spacing: 6) {
                        Text(session.sourceLanguage)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10))
                        Text(session.targetLanguage)
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(theme.primaryColor.opacity(0.8))
                    .textCase(.uppercase)
                    .tracking(0.5)

                    Spacer()

                    if isHovered || session.isFavorite {
                        HStack(spacing: 4) {
                            actionButton(
                                icon: session.isFavorite ? "star.fill" : "star",
                                isButtonHovered: hoveredStarId == session.id,
                                hoverColor: theme.primaryColor,
                                action: {
                                    Task {
                                        await historyViewModel.toggleFavorite(id: session.id)
                                    }
                                }
                            )
                            .onHover { hovering in
                                hoveredStarId = hovering ? session.id : nil
                            }

                            if isHovered {
                                actionButton(
                                    icon: "trash",
                                    isButtonHovered: hoveredDeleteId == session.id,
                                    hoverColor: Color.red.opacity(0.7),
                                    action: {
                                        Task {
                                            await historyViewModel.deleteSession(id: session.id)
                                        }
                                    }
                                )
                                .onHover { hovering in
                                    hoveredDeleteId = hovering ? session.id : nil
                                }
                            }
                        }
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .offset(x: 4)),
                            removal: .opacity.combined(with: .offset(x: 4))
                        ))
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(userMessage)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(theme.textPrimary.opacity(0.9))
                        .lineLimit(1)

                    Text(assistantMessage)
                        .font(.system(size: 12))
                        .foregroundColor(theme.textTertiary)
                        .lineLimit(1)
                }

                HStack {
                    Spacer()
                    Text(formatDate(session.createdAt))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(theme.textPlaceholder.opacity(0.5))
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: GlassRadius.large)
                    .fill(isHovered ? Color.white.opacity(0.04) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: GlassRadius.large)
                    .stroke(isHovered ? Color.white.opacity(0.05) : Color.clear, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: GlassRadius.large))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                hoveredSessionId = hovering ? session.id : nil
            }
        }
    }

    // MARK: - Action Button

    private func actionButton(
        icon: String,
        isButtonHovered: Bool,
        hoverColor: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(isButtonHovered ? hoverColor : theme.textTertiary)
                .frame(width: 28, height: 28)
                .background(Color(red: 0.09, green: 0.09, blue: 0.11).opacity(0.8))
                .cornerRadius(GlassRadius.small)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Bottom Action

    private var bottomActionView: some View {
        VStack {
            Button(action: {
                showClearConfirmation = true
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "clock.badge.xmark")
                        .font(.system(size: 18))
                    Text("Clear All History")
                        .font(.system(size: 11, weight: .bold))
                        .textCase(.uppercase)
                        .tracking(3)
                }
                .foregroundColor(theme.textTertiary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(Color.clear)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(16)
        .background(Color.black.opacity(0.2))
        .overlay(
            Rectangle()
                .fill(Color.white.opacity(0.05))
                .frame(height: 1),
            alignment: .top
        )
    }

    // MARK: - Helper Methods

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

// MARK: - Scroll Tracking

private enum HistoryScrollCoordinateSpace {
    static let name = "HistoryScrollCoordinateSpace"
}

private struct VisibleSessionPosition: Equatable {
    let id: UUID
    let groupKey: String
    let minY: CGFloat
}

private struct VisibleSessionPositionPreferenceKey: PreferenceKey {
    static var defaultValue: [UUID: VisibleSessionPosition] = [:]

    static func reduce(value: inout [UUID: VisibleSessionPosition], nextValue: () -> [UUID: VisibleSessionPosition]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

#Preview("Dark") {
    HistoryPanelView(
        historyViewModel: HistoryViewModel(),
        onSelectSession: { _ in }
    )
    .frame(width: 400, height: 600)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    HistoryPanelView(
        historyViewModel: HistoryViewModel(),
        onSelectSession: { _ in }
    )
    .frame(width: 400, height: 600)
    .withTheme()
    .preferredColorScheme(.light)
}
