import SwiftUI

// MARK: - Type-Erased Theme Colors Wrapper

struct AnyThemeColors: ThemeColors {
    private let _windowBackground: Color
    private let _windowBackgroundTranslucent: Color
    private let _outerBackground: Color
    private let _glassPanelBackground: Color
    private let _cardBackground: Color
    private let _inputBackground: Color
    private let _footerBackground: Color
    private let _outputBackground: Color
    private let _insightsBackground: Color
    private let _textPrimary: Color
    private let _textSecondary: Color
    private let _textTertiary: Color
    private let _textPlaceholder: Color
    private let _borderColor: Color
    private let _borderColorHover: Color
    private let _dividerColor: Color
    private let _buttonSecondaryBackground: Color
    private let _buttonSecondaryHover: Color
    private let _primaryColor: Color
    private let _glowBlue: Color
    private let _glowPurple: Color
    private let _shadowColor: Color
    private let _statusSuccess: Color
    private let _statusError: Color
    private let _statusWarning: Color
    private let _statusInfo: Color
    private let _deleteAction: Color
    private let _hoverOverlay: Color
    private let _subtleBorder: Color
    private let _surfaceOverlay: Color

    init(_ base: some ThemeColors) {
        _windowBackground = base.windowBackground
        _windowBackgroundTranslucent = base.windowBackgroundTranslucent
        _outerBackground = base.outerBackground
        _glassPanelBackground = base.glassPanelBackground
        _cardBackground = base.cardBackground
        _inputBackground = base.inputBackground
        _footerBackground = base.footerBackground
        _outputBackground = base.outputBackground
        _insightsBackground = base.insightsBackground
        _textPrimary = base.textPrimary
        _textSecondary = base.textSecondary
        _textTertiary = base.textTertiary
        _textPlaceholder = base.textPlaceholder
        _borderColor = base.borderColor
        _borderColorHover = base.borderColorHover
        _dividerColor = base.dividerColor
        _buttonSecondaryBackground = base.buttonSecondaryBackground
        _buttonSecondaryHover = base.buttonSecondaryHover
        _primaryColor = base.primaryColor
        _glowBlue = base.glowBlue
        _glowPurple = base.glowPurple
        _shadowColor = base.shadowColor
        _statusSuccess = base.statusSuccess
        _statusError = base.statusError
        _statusWarning = base.statusWarning
        _statusInfo = base.statusInfo
        _deleteAction = base.deleteAction
        _hoverOverlay = base.hoverOverlay
        _subtleBorder = base.subtleBorder
        _surfaceOverlay = base.surfaceOverlay
    }

    var windowBackground: Color { _windowBackground }
    var windowBackgroundTranslucent: Color { _windowBackgroundTranslucent }
    var outerBackground: Color { _outerBackground }
    var glassPanelBackground: Color { _glassPanelBackground }
    var cardBackground: Color { _cardBackground }
    var inputBackground: Color { _inputBackground }
    var footerBackground: Color { _footerBackground }
    var outputBackground: Color { _outputBackground }
    var insightsBackground: Color { _insightsBackground }
    var textPrimary: Color { _textPrimary }
    var textSecondary: Color { _textSecondary }
    var textTertiary: Color { _textTertiary }
    var textPlaceholder: Color { _textPlaceholder }
    var borderColor: Color { _borderColor }
    var borderColorHover: Color { _borderColorHover }
    var dividerColor: Color { _dividerColor }
    var buttonSecondaryBackground: Color { _buttonSecondaryBackground }
    var buttonSecondaryHover: Color { _buttonSecondaryHover }
    var primaryColor: Color { _primaryColor }
    var glowBlue: Color { _glowBlue }
    var glowPurple: Color { _glowPurple }
    var shadowColor: Color { _shadowColor }
    var statusSuccess: Color { _statusSuccess }
    var statusError: Color { _statusError }
    var statusWarning: Color { _statusWarning }
    var statusInfo: Color { _statusInfo }
    var deleteAction: Color { _deleteAction }
    var hoverOverlay: Color { _hoverOverlay }
    var subtleBorder: Color { _subtleBorder }
    var surfaceOverlay: Color { _surfaceOverlay }
}

// MARK: - Accent Override Theme

struct AccentOverrideTheme: ThemeColors {
    private let base: AnyThemeColors
    private let _primaryColor: Color
    private let _glowBlue: Color

    init(base: AnyThemeColors, accentColor: Color) {
        self.base = base
        self._primaryColor = accentColor
        self._glowBlue = accentColor.opacity(0.15)
    }

    var windowBackground: Color { base.windowBackground }
    var windowBackgroundTranslucent: Color { base.windowBackgroundTranslucent }
    var outerBackground: Color { base.outerBackground }
    var glassPanelBackground: Color { base.glassPanelBackground }
    var cardBackground: Color { base.cardBackground }
    var inputBackground: Color { base.inputBackground }
    var footerBackground: Color { base.footerBackground }
    var outputBackground: Color { base.outputBackground }
    var insightsBackground: Color { base.insightsBackground }
    var textPrimary: Color { base.textPrimary }
    var textSecondary: Color { base.textSecondary }
    var textTertiary: Color { base.textTertiary }
    var textPlaceholder: Color { base.textPlaceholder }
    var borderColor: Color { base.borderColor }
    var borderColorHover: Color { base.borderColorHover }
    var dividerColor: Color { base.dividerColor }
    var buttonSecondaryBackground: Color { base.buttonSecondaryBackground }
    var buttonSecondaryHover: Color { base.buttonSecondaryHover }
    var primaryColor: Color { _primaryColor }
    var glowBlue: Color { _glowBlue }
    var glowPurple: Color { base.glowPurple }
    var shadowColor: Color { base.shadowColor }
    var statusSuccess: Color { base.statusSuccess }
    var statusError: Color { base.statusError }
    var statusWarning: Color { base.statusWarning }
    var statusInfo: Color { base.statusInfo }
    var deleteAction: Color { base.deleteAction }
    var hoverOverlay: Color { base.hoverOverlay }
    var subtleBorder: Color { base.subtleBorder }
    var surfaceOverlay: Color { base.surfaceOverlay }
}
