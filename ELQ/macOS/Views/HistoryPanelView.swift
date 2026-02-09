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
        .padding(.bottom, 8)
    }

    // MARK: - Session List

    private var sessionList: some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                ForEach(historyViewModel.groupedSessions, id: \.key) { group in
                    Section {
                        ForEach(group.sessions) { session in
                            sessionItemCard(session)
                                .padding(.bottom, 8)
                        }
                    } header: {
                        sectionHeader(group.key)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    // MARK: - Section Header

    private func sectionHeader(_ title: String) -> some View {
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
        .background(theme.windowBackgroundTranslucent)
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

                    if isHovered {
                        HStack(spacing: 4) {
                            actionButton(
                                icon: "star",
                                isButtonHovered: hoveredStarId == session.id,
                                hoverColor: theme.primaryColor,
                                action: {}
                            )
                            .onHover { hovering in
                                hoveredStarId = hovering ? session.id : nil
                            }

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
                Task {
                    await historyViewModel.deleteAllSessions()
                }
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
