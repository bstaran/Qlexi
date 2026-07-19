//
//  MainPopoverView+Sidebar.swift
//  ELQ
//

import SwiftUI

// MARK: - Sidebar Views

extension MainPopoverView {
    // MARK: - Sidebar Column

    @ViewBuilder
    var sidebarColumn: some View {
        @Bindable var coordinator = coordinator

        switch coordinator.sidebarPresentation {
        case .expanded:
            if coordinator.selectedTab == .settings {
                SettingsSidebarView(
                    coordinator: coordinator,
                    topContentPadding: Layout.sidebarContentTopPadding
                )
            } else {
                MainSidebarView(
                    selectedTab: $coordinator.selectedTab,
                    topContentPadding: Layout.sidebarContentTopPadding
                )
            }
        case .iconOnly:
            if coordinator.selectedTab == .settings {
                SettingsIconRailView(coordinator: coordinator)
            } else {
                IconNavigationBar(selectedTab: $coordinator.selectedTab)
            }
        }
    }
}
