import Foundation

/// Shared main-window navigation items for expanded List and icon-rail adapters.
enum MainNavigation {
    static let primaryTabs: [NavigationTab] = [.translate, .history, .vocabulary]
    static let settingsTab: NavigationTab = .settings

    static var primaryItems: [MainSidebarItem] {
        primaryTabs.map(MainSidebarItem.init)
    }

    static var settingsItem: MainSidebarItem {
        MainSidebarItem(tab: settingsTab)
    }
}
