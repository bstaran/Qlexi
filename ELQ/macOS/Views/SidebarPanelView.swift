//
//  SidebarPanelView.swift
//  ELQ
//

import SwiftUI

enum SidebarTab: String, CaseIterable {
    case history
    case vocabulary

    var label: String {
        switch self {
        case .history: return "History"
        case .vocabulary: return "Vocabulary"
        }
    }

    var icon: String {
        switch self {
        case .history: return "clock.arrow.circlepath"
        case .vocabulary: return "character.book.closed"
        }
    }
}

struct SidebarPanelView: View {
    // MARK: - Properties

    @Environment(\.theme) private var theme
    @Binding var isPresented: Bool
    @Binding var selectedTab: SidebarTab
    @Bindable var historyViewModel: HistoryViewModel
    @Bindable var vocabularyViewModel: VocabularyViewModel
    let onSelectSession: (TranslationSession) -> Void

    @State private var isCloseButtonHovered = false

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: 28)

            headerView
            tabContent
        }
        .overlay(
            Rectangle()
                .fill(theme.borderColor)
                .frame(width: 1),
            alignment: .trailing
        )
    }

    // MARK: - Header View

    private var headerView: some View {
        VStack(spacing: 0) {
            headerTitle
            tabBar
        }
    }

    // MARK: - Header Title

    private var headerTitle: some View {
        HStack {
            Text("Hub")
                .font(.system(size: 18, weight: .semibold))
                .tracking(-0.3)
                .foregroundColor(theme.textPrimary)

            Spacer()

            Button(action: {
                isPresented = false
            }) {
                Image(systemName: "xmark")
                    .font(.system(size: 14))
                    .foregroundColor(theme.textTertiary)
                    .frame(width: 32, height: 32)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(isCloseButtonHovered ? 0.05 : 0))
                    )
            }
            .buttonStyle(.plain)
            .onHover { hovering in
                isCloseButtonHovered = hovering
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 32)
    }

    // MARK: - Tab Bar

    private var tabBar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 32) {
                ForEach(SidebarTab.allCases, id: \.self) { tab in
                    tabItem(tab)
                }
                Spacer()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 8)

            Rectangle()
                .fill(Color.white.opacity(0.05))
                .frame(height: 1)
        }
        .padding(.bottom, 24)
    }

    // MARK: - Tab Item

    private func tabItem(_ tab: SidebarTab) -> some View {
        Button(action: {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedTab = tab
            }
        }) {
            VStack(spacing: 6) {
                Text(tab.label)
                    .font(.system(size: 14, weight: selectedTab == tab ? .semibold : .medium))
                    .foregroundColor(selectedTab == tab ? theme.textPrimary : theme.textTertiary)

                Circle()
                    .fill(theme.primaryColor)
                    .frame(width: 4, height: 4)
                    .opacity(selectedTab == tab ? 1 : 0)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Tab Content

    private var tabContent: some View {
        Group {
            switch selectedTab {
            case .history:
                HistoryPanelView(
                    historyViewModel: historyViewModel,
                    onSelectSession: onSelectSession
                )
            case .vocabulary:
                VocabularyPanelView(
                    vocabularyViewModel: vocabularyViewModel
                )
            }
        }
    }
}
