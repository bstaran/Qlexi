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
    @Binding var isPresented: Bool
    @Bindable var historyViewModel: HistoryViewModel
    let onSelectSession: (TranslationSession) -> Void

    // MARK: - State

    @State private var hoveredSessionId: UUID?

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: 28)

            headerView
            searchBar
            sessionList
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
                await historyViewModel.loadSessions()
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

                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 16))
                        .foregroundColor(theme.primaryColor)
                }

                Text("History")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(theme.textPrimary)
                    .tracking(-0.5)
            }

            Spacer()

            Button(action: {
                isPresented = false
            }) {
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

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16))
                .foregroundColor(theme.textPlaceholder)

            TextField("Search past translations...", text: $historyViewModel.searchText)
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

    // MARK: - Session List

    private var sessionList: some View {
        ScrollView {
            LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                ForEach(Array(historyViewModel.groupedSessions.keys.sorted()), id: \.self) { key in
                    if let sessions = historyViewModel.groupedSessions[key], !sessions.isEmpty {
                        Section {
                            ForEach(sessions) { session in
                                sessionItemCard(session)
                                    .padding(.bottom, 8)
                            }
                        } header: {
                            sectionHeader(key)
                        }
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
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(theme.textTertiary)
                .textCase(.uppercase)
                .tracking(1.5)

            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 16)
        .background(theme.windowBackgroundTranslucent)
    }

    // MARK: - Session Item Card

    private func sessionItemCard(_ session: TranslationSession) -> some View {
        let isHovered = hoveredSessionId == session.id

        let userMessage = session.messages.first(where: { $0.role == .user })?.content ?? ""
        let assistantMessage = session.messages.first(where: { $0.role == .assistant })?.content ?? ""

        return Button(action: {
            onSelectSession(session)
            isPresented = false
        }) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    HStack(spacing: 8) {
                        Text(session.sourceLanguage)
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10))
                        Text(session.targetLanguage)
                    }
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(theme.primaryColor)
                    .textCase(.uppercase)
                    .tracking(0.5)

                    Spacer()

                    if isHovered {
                        HStack(spacing: 4) {
                            actionButton(icon: "star")
                            actionButton(icon: "doc.on.doc")
                        }
                        .transition(.opacity)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(userMessage)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(theme.textPrimary.opacity(0.9))
                        .lineLimit(1)

                    Text(assistantMessage)
                        .font(.system(size: 14))
                        .foregroundColor(theme.textPlaceholder)
                        .lineLimit(1)
                }

                HStack {
                    Spacer()
                    Text(formatDate(session.createdAt))
                        .font(.system(size: 10))
                        .foregroundColor(theme.textPlaceholder.opacity(0.8))
                }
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
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                hoveredSessionId = hovering ? session.id : nil
            }
        }
    }

    private func actionButton(icon: String) -> some View {
        Button(action: {}) {
            Image(systemName: icon)
                .font(.system(size: 12))
                .foregroundColor(theme.textSecondary)
                .frame(width: 28, height: 28)
                .background(theme.windowBackground.opacity(0.8))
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
                    Image(systemName: "trash")
                        .font(.system(size: 16))
                    Text("Clear all history")
                        .font(.system(size: 14, weight: .medium))
                }
                .foregroundColor(theme.textPlaceholder)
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
                .fill(theme.borderColor)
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
        isPresented: .constant(true),
        historyViewModel: HistoryViewModel(),
        onSelectSession: { _ in }
    )
    .frame(width: 400, height: 600)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    HistoryPanelView(
        isPresented: .constant(true),
        historyViewModel: HistoryViewModel(),
        onSelectSession: { _ in }
    )
    .frame(width: 400, height: 600)
    .withTheme()
    .preferredColorScheme(.light)
}
