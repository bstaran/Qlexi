//
//  MainPopoverView+Sidebar.swift
//  ELQ
//

import SwiftUI

// MARK: - Sidebar Views

extension MainPopoverView {

    // MARK: - Secondary Sidebar

    @ViewBuilder
    var secondarySidebar: some View {
        switch selectedTab {
        case .translate:
            EmptyView()
        case .history:
            historySidebar
        case .vocabulary:
            vocabularySidebar
        case .settings:
            settingsSidebar
        }
    }

    // MARK: - History Sidebar

    private var historySidebar: some View {
        HStack(spacing: 0) {
            HistoryPanelView(
                historyViewModel: historyViewModel,
                onSelectSession: selectSessionAction
            )
            .frame(width: Layout.secondarySidebarWidth)

            Rectangle()
                .fill(theme.dividerColor)
                .frame(width: 1)
        }
    }

    // MARK: - Vocabulary Sidebar

    private var vocabularySidebar: some View {
        HStack(spacing: 0) {
            VocabularyPanelView(vocabularyViewModel: vocabularyViewModel)
                .frame(width: Layout.secondarySidebarWidth)

            Rectangle()
                .fill(theme.dividerColor)
                .frame(width: 1)
        }
    }

    // MARK: - Settings Sidebar

    var settingsSidebar: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("APPLICATION")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(theme.textPlaceholder)
                    .tracking(1.5)
                    .padding(.horizontal, 12)
                    .padding(.top, 16)
                    .padding(.bottom, 8)

                ForEach(SettingsView.Tabs.allCases, id: \.self) { tab in
                    SidebarMenuItem(
                        icon: tab.icon,
                        title: tab.title,
                        isSelected: settingsTab == tab
                    ) {
                        settingsTab = tab
                    }
                }

                Spacer()

                VStack(alignment: .leading, spacing: 4) {
                    Text("ELQ")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(theme.primaryColor)
                    Text("AI-Powered Translator")
                        .font(.system(size: 12))
                        .foregroundColor(theme.textSecondary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
            }
            .frame(width: Layout.settingsSidebarWidth)

            Rectangle()
                .fill(theme.dividerColor)
                .frame(width: 1)
        }
    }
}
