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
    @State private var showClearConfirmation = false
    @AppStorage("historySortOrder") private var historySortOrderRaw = HistorySortOrder.newest.rawValue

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
        HStack(spacing: 10) {
            searchField
            sortOrderPicker
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }

    private var searchField: some View {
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
        .background(theme.surfaceOverlay)
        .cornerRadius(GlassRadius.medium)
        .overlay(
            RoundedRectangle(cornerRadius: GlassRadius.medium)
                .stroke(theme.borderColor, lineWidth: 1)
        )
        .frame(maxWidth: .infinity)
    }

    private var sortOrderPicker: some View {
        Picker("", selection: historySortOrderBinding) {
            ForEach(HistorySortOrder.allCases) { order in
                Text(order.displayName).tag(order.rawValue)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .frame(width: 132)
    }

    // MARK: - Session List

    private var sessionList: some View {
        let sessions = historyViewModel.sortedSessions(order: historySortOrder)

        return ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(sessions) { session in
                    sessionItemCard(session)
                        .padding(.bottom, 8)
                }
            }
            .padding(.top, 8)
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
            .background(OverlayScrollBarStyler())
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
                                    hoverColor: theme.deleteAction,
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
                    .fill(isHovered ? theme.hoverOverlay : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: GlassRadius.large)
                    .stroke(isHovered ? theme.subtleBorder : Color.clear, lineWidth: 1)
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
        .background(theme.footerBackground)
        .overlay(
            Rectangle()
                .fill(theme.subtleBorder)
                .frame(height: 1),
            alignment: .top
        )
    }

    // MARK: - Helper Methods

    private var historySortOrder: HistorySortOrder {
        HistorySortOrder(rawValue: historySortOrderRaw) ?? .newest
    }

    private var historySortOrderBinding: Binding<String> {
        Binding(
            get: {
                historySortOrder.rawValue
            },
            set: { newValue in
                historySortOrderRaw = HistorySortOrder(rawValue: newValue)?.rawValue ?? HistorySortOrder.newest.rawValue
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
