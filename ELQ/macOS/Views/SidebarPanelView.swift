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
    @Binding var selectedTab: SidebarTab
    @Bindable var historyViewModel: HistoryViewModel
    @Bindable var vocabularyViewModel: VocabularyViewModel
    let onSelectSession: (TranslationSession) -> Void

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: 28)

            tabBar
            tabContent
        }
        .overlay(
            Rectangle()
                .fill(theme.borderColor)
                .frame(width: 1),
            alignment: .trailing
        )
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
                .fill(theme.subtleBorder)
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

// MARK: - Preview

#Preview("Dark") {
    SidebarPanelView(
        selectedTab: .constant(.history),
        historyViewModel: HistoryViewModel(),
        vocabularyViewModel: VocabularyViewModel(),
        onSelectSession: { _ in }
    )
    .frame(width: 300, height: 500)
    .withTheme()
    .preferredColorScheme(.dark)
}

#Preview("Light") {
    SidebarPanelView(
        selectedTab: .constant(.history),
        historyViewModel: HistoryViewModel(),
        vocabularyViewModel: VocabularyViewModel(),
        onSelectSession: { _ in }
    )
    .frame(width: 300, height: 500)
    .withTheme()
    .preferredColorScheme(.light)
}
