import SwiftUI

// MARK: - App Radius Scale

internal enum AppRadius {
    internal static let xSmall: CGFloat = 4
    internal static let small: CGFloat = 8
    internal static let medium: CGFloat = 12
    internal static let large: CGFloat = 16

    internal static func shape(_ radius: CGFloat) -> RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
    }
}

/// Temporary compatibility alias removed in Phase 2.
internal typealias GlassRadius = AppRadius
