//
//  MainPopoverView+Sidebar.swift
//  QLexi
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
                isSettingsPresented: coordinator.isSettingsPresented,
                topContentPadding: Layout.sidebarContentTopPadding,
                onShowSettings: { coordinator.showSettings() }
            )
        case .iconOnly:
            IconNavigationBar(
                selectedTab: $coordinator.selectedTab,
                isSettingsPresented: coordinator.isSettingsPresented,
                onShowSettings: { coordinator.showSettings() }
            )
        }
    }
}
