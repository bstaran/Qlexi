import SwiftUI

// MARK: - Glass Radius Constants

struct GlassRadius {
    static let small: CGFloat = 8
    static let medium: CGFloat = 12
    static let large: CGFloat = 16
}

// MARK: - Theme Colors Protocol

protocol ThemeColors {
    // Background
    var windowBackground: Color { get }
    var windowBackgroundTranslucent: Color { get }
    var outerBackground: Color { get }
    var glassPanelBackground: Color { get }
    var cardBackground: Color { get }
    var inputBackground: Color { get }
    var footerBackground: Color { get }
    var outputBackground: Color { get }
    var insightsBackground: Color { get }

    // Text
    var textPrimary: Color { get }
    var textSecondary: Color { get }
    var textTertiary: Color { get }
    var textPlaceholder: Color { get }

    // Border
    var borderColor: Color { get }
    var borderColorHover: Color { get }
    var dividerColor: Color { get }

    // Interactive
    var buttonSecondaryBackground: Color { get }
    var buttonSecondaryHover: Color { get }

    // Accent (shared across themes)
    var primaryColor: Color { get }
    var glowBlue: Color { get }
    var glowPurple: Color { get }

    // Shadow
    var shadowColor: Color { get }

    // Status
    var statusSuccess: Color { get }
    var statusError: Color { get }
    var statusWarning: Color { get }
    var statusInfo: Color { get }

    // Action
    var deleteAction: Color { get }

    // Surface
    var hoverOverlay: Color { get }
    var subtleBorder: Color { get }
    var surfaceOverlay: Color { get }
}

// MARK: - Theme Environment Key

private struct ThemeKey: EnvironmentKey {
    static let defaultValue: AnyThemeColors = AnyThemeColors(DarkThemeColors())
}

extension EnvironmentValues {
    var theme: AnyThemeColors {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

// MARK: - Compact Mode Environment Key

private struct CompactModeKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    var compactMode: Bool {
        get { self[CompactModeKey.self] }
        set { self[CompactModeKey.self] = newValue }
    }
}

// MARK: - Theme Mode

enum AppThemeMode: String, CaseIterable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    var displayName: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }

    var icon: String {
        switch self {
        case .system: return "gear"
        case .light: return "sun.max"
        case .dark: return "moon"
        }
    }

    var description: String {
        switch self {
        case .system: return "Follows your Mac settings"
        case .light: return "Always use light mode"
        case .dark: return "Always use dark mode"
        }
    }
}
