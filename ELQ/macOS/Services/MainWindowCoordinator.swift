import Foundation
import SwiftUI

/// Main window navigation and translate-entry seam for AppKit and the SwiftUI shell.
@MainActor
@Observable
final class MainWindowCoordinator {
    // MARK: - Properties

    internal var selectedTab: NavigationTab = .translate
    internal var sidebarPresentation: SidebarPresentation = .expanded
    internal var selectedSettingsCategory: SettingsWorkspace.Category = .general

    /// Text waiting to open a Translation Session. Consumed by the translation workspace.
    private(set) var pendingTranslateText: String?

    // MARK: - Initialization

    nonisolated init() {}

    // MARK: - Navigation

    internal func selectTab(_ tab: NavigationTab) {
        selectedTab = tab
    }

    internal func showSettings() {
        selectedTab = .settings
    }

    internal func exitSettings() {
        selectedTab = .translate
    }

    internal func toggleSidebar() {
        sidebarPresentation.toggle()
    }

    // MARK: - Translate Entry

    /// Switch to Translate and queue text for the Translation Session workspace.
    internal func openTranslate(text: String) {
        selectedTab = .translate
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        pendingTranslateText = trimmed.isEmpty ? nil : trimmed
    }

    internal func consumePendingTranslateText() -> String? {
        let text = pendingTranslateText
        pendingTranslateText = nil
        return text
    }
}
