import Foundation

internal struct MainSidebarItem: Identifiable, Equatable {
    internal let id: String
    internal let title: String
    internal let systemImage: String
    internal let tab: NavigationTab

    nonisolated internal init(tab: NavigationTab) {
        self.id = tab.rawValue
        self.title = tab.label
        self.systemImage = tab.icon
        self.tab = tab
    }

    internal static let primaryItems: [MainSidebarItem] = [
        .translate, .history, .vocabulary
    ].map(MainSidebarItem.init)
}
