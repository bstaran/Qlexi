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
            MainSidebarView(
                selectedTab: $coordinator.selectedTab,
                topContentPadding: Layout.sidebarContentTopPadding
            )
        case .iconOnly:
            IconNavigationBar(selectedTab: $coordinator.selectedTab)
        }
    }
}
