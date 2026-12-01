import Foundation
import SwiftUI

enum TranslationEntry: Sendable {
    case request(text: String)
    case completed(session: TranslationSession)
}

/// Main window navigation and translate-entry seam for AppKit and the SwiftUI shell.
@MainActor
@Observable
final class MainWindowCoordinator {
    // MARK: - Properties

    internal var selectedTab: NavigationTab = .translate
    internal var sidebarPresentation: SidebarPresentation = .expanded
    internal var isSettingsPresented = false
    internal var selectedSettingsCategory: SettingsWorkspace.Category = .general

    /// Main window에 전달될 번역 요청 또는 완료된 Translation Session.
    private var pendingTranslationEntry: TranslationEntry?
    private(set) var pendingTranslationRevision = 0

    // MARK: - Initialization

    nonisolated init() {}

    // MARK: - Navigation

    internal func selectTab(_ tab: NavigationTab) {
        if tab == .settings {
            showSettings()
            return
        }
        isSettingsPresented = false
        selectedTab = tab
    }

    internal func showSettings() {
        isSettingsPresented = true
    }

    internal func exitSettings() {
        isSettingsPresented = false
    }

    internal func toggleSidebar() {
        guard !isSettingsPresented else { return }
        sidebarPresentation.toggle()
    }

    // MARK: - Translate Entry

    /// Switch to Translate and queue text for the Translation Session workspace.
    internal func openTranslate(text: String) {
        isSettingsPresented = false
        selectedTab = .translate
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            pendingTranslationEntry = nil
            return
        }
        pendingTranslationEntry = .request(text: trimmed)
        pendingTranslationRevision &+= 1
    }

    internal func openCompletedSession(_ session: TranslationSession) {
        isSettingsPresented = false
        selectedTab = .translate
        pendingTranslationEntry = .completed(session: session)
        pendingTranslationRevision &+= 1
    }

    internal func consumePendingTranslationEntry() -> TranslationEntry? {
        let entry = pendingTranslationEntry
        pendingTranslationEntry = nil
        return entry
    }
}
