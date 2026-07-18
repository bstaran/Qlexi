import Foundation
import SwiftUI

@MainActor
@Observable
final class MainWindowCoordinator {
    // MARK: - Types

    enum PendingAction: Equatable {
        case translate(text: String)
        case switchTab(NavigationTab)
    }

    // MARK: - Properties

    internal var pendingAction: PendingAction?
    internal var sidebarPresentation: SidebarPresentation = .expanded

    /// Temporary bridge for callers still using the boolean sidebar API.
    internal var isSidebarVisible: Bool {
        get { sidebarPresentation == .expanded }
        set { sidebarPresentation = newValue ? .expanded : .iconOnly }
    }

    // MARK: - Initialization

    nonisolated init() {}

    // MARK: - Internal Methods

    internal func requestTranslate(text: String) {
        pendingAction = .translate(text: text)
    }

    internal func requestSwitchTab(_ tab: NavigationTab) {
        pendingAction = .switchTab(tab)
    }

    internal func toggleSidebar() {
        sidebarPresentation.toggle()
    }

    internal func consumePendingAction() -> PendingAction? {
        let action = pendingAction
        pendingAction = nil
        return action
    }
}
