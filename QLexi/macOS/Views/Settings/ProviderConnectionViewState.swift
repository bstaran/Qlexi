//
//  ProviderConnectionViewState.swift
//  QLexi
//

import SwiftUI

// MARK: - Provider Connection View State

internal enum ProviderConnectionViewState: Equatable {
    case idle
    case checking
    case connected
    case failed

    internal var isBusy: Bool {
        switch self {
        case .checking:
            return true
        case .idle, .connected, .failed:
            return false
        }
    }

    internal var statusIcon: String {
        switch self {
        case .idle, .checking:
            return "clock"
        case .connected:
            return "checkmark.circle.fill"
        case .failed:
            return "exclamationmark.triangle.fill"
        }
    }

    internal func statusColor(theme: AnyThemeColors) -> Color {
        switch self {
        case .idle, .checking:
            return theme.statusWarning
        case .connected:
            return theme.statusSuccess
        case .failed:
            return theme.statusError
        }
    }
}
