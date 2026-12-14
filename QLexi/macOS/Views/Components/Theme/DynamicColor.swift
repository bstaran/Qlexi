import AppKit
import SwiftUI

// MARK: - Dynamic Color Helper

internal enum DynamicColor {
    /// Resolves per `NSAppearance` so SwiftUI follows Light/Dark and tests can resolve each.
    internal static func make(light: NSColor, dark: NSColor) -> Color {
        Color(nsColor: nsColor(light: light, dark: dark))
    }

    internal static func nsColor(light: NSColor, dark: NSColor) -> NSColor {
        NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return isDark ? dark : light
        }
    }
}
