import AppKit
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
    var stageBackground: Color { get }
    var inputBackground: Color { get }
    var footerBackground: Color { get }
    var outputBackground: Color { get }
    var insightsBackground: Color { get }

    // Text
    var textPrimary: Color { get }
    var textSecondary: Color { get }
    var textTertiary: Color { get }
    var textPlaceholder: Color { get }
    var textOnAccent: Color { get }

    // Border
    var borderColor: Color { get }
    var borderColorHover: Color { get }
    var dividerColor: Color { get }

    // Interactive
    var buttonSecondaryBackground: Color { get }
    var buttonSecondaryHover: Color { get }

    // Accent (shared across themes)
    var primaryColor: Color { get }
    var brandPrimary: Color { get }
    var brandPrimaryMuted: Color { get }
    var brandTintSurface: Color { get }

    // Shadow
    var shadowColor: Color { get }

    // Status
    var statusSuccess: Color { get }
    var statusError: Color { get }
    var statusWarning: Color { get }
    var statusInfo: Color { get }
    var successTint: Color { get }
    var errorTint: Color { get }
    var warningTint: Color { get }

    // Action
    var deleteAction: Color { get }

    // Surface
    var hoverOverlay: Color { get }
    var surfaceMuted: Color { get }
    var subtleBorder: Color { get }
    var surfaceOverlay: Color { get }
    var hudBackground: Color { get }
    var scrim: Color { get }

    // Capture
    var captureFill: Color { get }
    var captureLabelBackground: Color { get }
}

// MARK: - Theme Environment Key

private struct ThemeKey: EnvironmentKey {
    static let defaultValue = AnyThemeColors(SystemThemeColors())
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

// MARK: - System Theme Colors

struct SystemThemeColors: ThemeColors {
    // Background
    let windowBackground = Color(nsColor: .windowBackgroundColor)
    let windowBackgroundTranslucent = Color(nsColor: .windowBackgroundColor)
    let outerBackground = Color(nsColor: .underPageBackgroundColor)
    let glassPanelBackground = Color(nsColor: .controlBackgroundColor)
    let cardBackground = Color(nsColor: .controlBackgroundColor)
    let stageBackground = Color(nsColor: .controlBackgroundColor)
    let inputBackground = Color(nsColor: .textBackgroundColor)
    let footerBackground = Color(nsColor: .windowBackgroundColor)
    let outputBackground = Color(nsColor: .controlBackgroundColor)
    let insightsBackground = Color(nsColor: .windowBackgroundColor)

    // Text
    let textPrimary = Color(nsColor: .labelColor)
    let textSecondary = Color(nsColor: .secondaryLabelColor)
    let textTertiary = Color(nsColor: .tertiaryLabelColor)
    let textPlaceholder = Color(nsColor: .placeholderTextColor)
    let textOnAccent = Color.white

    // Border
    let borderColor = Color(nsColor: .separatorColor)
    let borderColorHover = Color(nsColor: .gridColor)
    let dividerColor = Color(nsColor: .separatorColor)

    // Interactive
    let buttonSecondaryBackground = Color(nsColor: .controlBackgroundColor)
    let buttonSecondaryHover = DynamicColor.make(
        light: NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.10),
        dark: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.12)
    )

    // Accent
    let brandPrimary: Color
    var brandPrimaryMuted: Color { brandPrimary.opacity(0.16) }
    var brandTintSurface: Color { brandPrimary.opacity(0.06) }
    var primaryColor: Color { brandPrimary }

    init(accentColor: Color = AppAccentColor.teal.color) {
        brandPrimary = accentColor
    }

    // Shadow
    let shadowColor = Color.black.opacity(0.18)

    // Status
    let statusSuccess = Color(nsColor: .systemGreen)
    let statusError = Color(nsColor: .systemRed)
    let statusWarning = Color(nsColor: .systemOrange)
    let statusInfo = Color(nsColor: .systemBlue)
    var successTint: Color { statusSuccess.opacity(0.14) }
    var errorTint: Color { statusError.opacity(0.14) }
    var warningTint: Color { statusWarning.opacity(0.14) }

    // Action
    let deleteAction = Color(nsColor: .systemRed)

    // Surface
    let hoverOverlay = DynamicColor.make(
        light: NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.06),
        dark: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.08)
    )
    let surfaceMuted = DynamicColor.make(
        light: NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.035),
        dark: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.05)
    )
    let subtleBorder = Color(nsColor: .separatorColor).opacity(0.7)
    let surfaceOverlay = Color(nsColor: .controlBackgroundColor)
    var hudBackground: Color { glassPanelBackground.opacity(0.82) }
    let scrim = DynamicColor.make(
        light: NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.28),
        dark: NSColor(srgbRed: 0, green: 0, blue: 0, alpha: 0.52)
    )

    // Capture
    var captureFill: Color { brandPrimary.opacity(0.12) }
    let captureLabelBackground = Color.black.opacity(0.75)
}
