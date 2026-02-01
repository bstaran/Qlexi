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
        HStack {
            tabSegment
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .padding(.top, 24)
    }

    // MARK: - Tab Segment

    private var tabSegment: some View {
        HStack(spacing: 0) {
            ForEach(SidebarTab.allCases, id: \.self) { tab in
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        selectedTab = tab
                    }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 12))
                        Text(tab.label)
                            .font(.system(size: 13, weight: selectedTab == tab ? .semibold : .regular))
                    }
                    .foregroundColor(selectedTab == tab ? theme.primaryColor : theme.textTertiary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(
                        selectedTab == tab
                            ? theme.primaryColor.opacity(0.12)
                            : Color.clear
                    )
                    .cornerRadius(GlassRadius.small)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(theme.buttonSecondaryBackground.opacity(0.5))
        .cornerRadius(GlassRadius.medium)
        .overlay(
            RoundedRectangle(cornerRadius: GlassRadius.medium)
                .stroke(theme.borderColor.opacity(0.5), lineWidth: 1)
        )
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
