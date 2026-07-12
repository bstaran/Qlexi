//
//  MainPopoverView+Sidebar.swift
//  ELQ
//

import SwiftUI

// MARK: - Sidebar Views

extension MainPopoverView {
    // MARK: - Main Sidebar

    var mainSidebar: some View {
        MainSidebarView(
            selectedTab: $selectedTab,
            topContentPadding: Layout.sidebarContentTopPadding
        )
    }
}
