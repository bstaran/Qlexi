import SwiftUI

// MARK: - Dark Theme Colors

struct DarkThemeColors: ThemeColors {
    // Background
    let windowBackground = Color(red: 16/255, green: 25/255, blue: 34/255)
    let windowBackgroundTranslucent = Color(red: 16/255, green: 25/255, blue: 34/255).opacity(0.6)
    let outerBackground = Color(red: 10/255, green: 12/255, blue: 18/255)
    let glassPanelBackground = Color(red: 16/255, green: 25/255, blue: 34/255).opacity(0.75)
    let cardBackground = Color(red: 24/255, green: 35/255, blue: 46/255).opacity(0.5)
    let inputBackground = Color.black.opacity(0.3)
    let footerBackground = Color.black.opacity(0.2)
    let outputBackground = Color.white.opacity(0.02)
    let insightsBackground = Color.black.opacity(0.1)

    // Text
    let textPrimary = Color.white
    let textSecondary = Color.white.opacity(0.7)
    let textTertiary = Color.white.opacity(0.5)
    let textPlaceholder = Color.white.opacity(0.3)

    // Border
    let borderColor = Color.white.opacity(0.1)
    let borderColorHover = Color.white.opacity(0.2)
    let dividerColor = Color.white.opacity(0.05)

    // Interactive
    let buttonSecondaryBackground = Color.white.opacity(0.1)
    let buttonSecondaryHover = Color.white.opacity(0.15)

    // Accent
    let primaryColor = Color(red: 38/255, green: 140/255, blue: 242/255)
    let glowBlue = Color(red: 38/255, green: 140/255, blue: 242/255).opacity(0.15)
    let glowPurple = Color(red: 168/255, green: 85/255, blue: 247/255).opacity(0.1)

    // Shadow
    let shadowColor = Color.black.opacity(0.3)

    // Status
    let statusSuccess = Color.green
    let statusError = Color.red.opacity(0.8)
    let statusWarning = Color.orange
    let statusInfo = Color.purple

    // Action
    let deleteAction = Color.red.opacity(0.7)

    // Surface
    let hoverOverlay = Color.white.opacity(0.04)
    let subtleBorder = Color.white.opacity(0.05)
    let surfaceOverlay = Color.white.opacity(0.03)
}
