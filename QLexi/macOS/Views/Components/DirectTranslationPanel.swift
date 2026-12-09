import AppKit
import SwiftUI

// MARK: - DirectTranslationPanel

class DirectTranslationPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

// MARK: - DirectTranslationPresentationState

internal struct DirectTranslationPresentationState {
    private var generation = 0
    internal private(set) var activeID: Int?

    internal mutating func begin() -> Int {
        generation &+= 1
        activeID = generation
        return generation
    }

    internal mutating func end() {
        activeID = nil
    }

    internal func isActive(_ presentationID: Int) -> Bool {
        activeID == presentationID
    }
}

// MARK: - DirectTranslationPinState

internal struct DirectTranslationPinState {
    internal private(set) var isPinned = false
    internal private(set) var preservesPanelPosition = false

    internal var allowsContextDismissal: Bool {
        !isPinned
    }

    internal var isMovableByWindowBackground: Bool {
        isPinned
    }

    internal mutating func setPinned(_ isPinned: Bool) {
        self.isPinned = isPinned
        if isPinned {
            preservesPanelPosition = true
        }
    }

    internal mutating func reset() {
        isPinned = false
        preservesPanelPosition = false
    }
}

// MARK: - DirectTranslationDismissPolicy

internal enum DirectTranslationDismissPolicy {
    case settings(DirectTranslationQuickAccessSettings)
    case manualUntilFocusChanges

    internal var allowsPin: Bool {
        switch self {
        case .settings:
            return true
        case .manualUntilFocusChanges:
            return true
        }
    }

    internal var autoDismissSettings: DirectTranslationQuickAccessSettings? {
        switch self {
        case let .settings(settings):
            return settings
        case .manualUntilFocusChanges:
            return nil
        }
    }
}
