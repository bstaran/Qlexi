import SwiftUI

// MARK: - Light Theme Colors

struct LightThemeColors: ThemeColors {
    // Background
    let windowBackground = Color(red: 248/255, green: 250/255, blue: 252/255)
    let windowBackgroundTranslucent = Color(red: 248/255, green: 250/255, blue: 252/255).opacity(0.9)
    let outerBackground = Color(red: 241/255, green: 245/255, blue: 249/255)
    let glassPanelBackground = Color.white.opacity(0.9)
    let cardBackground = Color.white
    let inputBackground = Color(red: 241/255, green: 245/255, blue: 249/255)
    let footerBackground = Color(red: 248/255, green: 250/255, blue: 252/255)
    let outputBackground = Color(red: 248/255, green: 250/255, blue: 252/255)
    let insightsBackground = Color(red: 241/255, green: 245/255, blue: 249/255)

    // Text
    let textPrimary = Color(red: 15/255, green: 23/255, blue: 42/255)
    let textSecondary = Color(red: 71/255, green: 85/255, blue: 105/255)
    let textTertiary = Color(red: 100/255, green: 116/255, blue: 139/255)
    let textPlaceholder = Color(red: 148/255, green: 163/255, blue: 184/255)

    // Border
    let borderColor = Color.black.opacity(0.1)
    let borderColorHover = Color.black.opacity(0.15)
    let dividerColor = Color.black.opacity(0.05)

    // Interactive
    let buttonSecondaryBackground = Color.black.opacity(0.05)
    let buttonSecondaryHover = Color.black.opacity(0.1)

    // Accent (same as dark theme)
    let primaryColor = Color(red: 38/255, green: 140/255, blue: 242/255)
    let glowBlue = Color(red: 38/255, green: 140/255, blue: 242/255).opacity(0.1)
    let glowPurple = Color(red: 168/255, green: 85/255, blue: 247/255).opacity(0.08)

    // Shadow
    let shadowColor = Color.black.opacity(0.1)

    // Status
    let statusSuccess = Color.green
    let statusError = Color.red.opacity(0.8)
    let statusWarning = Color.orange
    let statusInfo = Color.purple

    // Action
    let deleteAction = Color.red.opacity(0.7)

    // Surface
    let hoverOverlay = Color.black.opacity(0.04)
    let subtleBorder = Color.black.opacity(0.08)
    let surfaceOverlay = Color.black.opacity(0.03)
}
