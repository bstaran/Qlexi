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
        switch coordinator.sidebarPresentation {
        case .expanded:
            mainSidebar
        case .iconOnly:
            IconNavigationBar(selectedTab: $selectedTab)
        }
    }

    // MARK: - Main Sidebar

    var mainSidebar: some View {
        MainSidebarView(
            selectedTab: $selectedTab,
            topContentPadding: Layout.sidebarContentTopPadding
        )
    }
}
