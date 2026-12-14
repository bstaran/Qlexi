import SwiftUI

// MARK: - Type-Erased Theme Colors Wrapper

struct AnyThemeColors: ThemeColors {
    private let _windowBackground: Color
    private let _windowBackgroundTranslucent: Color
    private let _outerBackground: Color
    private let _glassPanelBackground: Color
    private let _cardBackground: Color
    private let _stageBackground: Color
    private let _inputBackground: Color
    private let _footerBackground: Color
    private let _outputBackground: Color
    private let _insightsBackground: Color
    private let _textPrimary: Color
    private let _textSecondary: Color
    private let _textTertiary: Color
    private let _textPlaceholder: Color
    private let _textOnAccent: Color
    private let _borderColor: Color
    private let _borderColorHover: Color
    private let _dividerColor: Color
    private let _buttonSecondaryBackground: Color
    private let _buttonSecondaryHover: Color
    private let _primaryColor: Color
    private let _brandPrimary: Color
    private let _brandPrimaryMuted: Color
    private let _brandTintSurface: Color
    private let _shadowColor: Color
    private let _statusSuccess: Color
    private let _statusError: Color
    private let _statusWarning: Color
    private let _statusInfo: Color
    private let _successTint: Color
    private let _errorTint: Color
    private let _warningTint: Color
    private let _deleteAction: Color
    private let _hoverOverlay: Color
    private let _surfaceMuted: Color
    private let _subtleBorder: Color
    private let _surfaceOverlay: Color
    private let _hudBackground: Color
    private let _scrim: Color
    private let _captureFill: Color
    private let _captureLabelBackground: Color

    init(_ base: some ThemeColors) {
        _windowBackground = base.windowBackground
        _windowBackgroundTranslucent = base.windowBackgroundTranslucent
        _outerBackground = base.outerBackground
        _glassPanelBackground = base.glassPanelBackground
        _cardBackground = base.cardBackground
        _stageBackground = base.stageBackground
        _inputBackground = base.inputBackground
        _footerBackground = base.footerBackground
        _outputBackground = base.outputBackground
        _insightsBackground = base.insightsBackground
        _textPrimary = base.textPrimary
        _textSecondary = base.textSecondary
        _textTertiary = base.textTertiary
        _textPlaceholder = base.textPlaceholder
        _textOnAccent = base.textOnAccent
        _borderColor = base.borderColor
        _borderColorHover = base.borderColorHover
        _dividerColor = base.dividerColor
        _buttonSecondaryBackground = base.buttonSecondaryBackground
        _buttonSecondaryHover = base.buttonSecondaryHover
        _primaryColor = base.primaryColor
        _brandPrimary = base.brandPrimary
        _brandPrimaryMuted = base.brandPrimaryMuted
        _brandTintSurface = base.brandTintSurface
        _shadowColor = base.shadowColor
        _statusSuccess = base.statusSuccess
        _statusError = base.statusError
        _statusWarning = base.statusWarning
        _statusInfo = base.statusInfo
        _successTint = base.successTint
        _errorTint = base.errorTint
        _warningTint = base.warningTint
        _deleteAction = base.deleteAction
        _hoverOverlay = base.hoverOverlay
        _surfaceMuted = base.surfaceMuted
        _subtleBorder = base.subtleBorder
        _surfaceOverlay = base.surfaceOverlay
        _hudBackground = base.hudBackground
        _scrim = base.scrim
        _captureFill = base.captureFill
        _captureLabelBackground = base.captureLabelBackground
    }

    var windowBackground: Color { _windowBackground }
    var windowBackgroundTranslucent: Color { _windowBackgroundTranslucent }
    var outerBackground: Color { _outerBackground }
    var glassPanelBackground: Color { _glassPanelBackground }
    var cardBackground: Color { _cardBackground }
    var stageBackground: Color { _stageBackground }
    var inputBackground: Color { _inputBackground }
    var footerBackground: Color { _footerBackground }
    var outputBackground: Color { _outputBackground }
    var insightsBackground: Color { _insightsBackground }
    var textPrimary: Color { _textPrimary }
    var textSecondary: Color { _textSecondary }
    var textTertiary: Color { _textTertiary }
    var textPlaceholder: Color { _textPlaceholder }
    var textOnAccent: Color { _textOnAccent }
    var borderColor: Color { _borderColor }
    var borderColorHover: Color { _borderColorHover }
    var dividerColor: Color { _dividerColor }
    var buttonSecondaryBackground: Color { _buttonSecondaryBackground }
    var buttonSecondaryHover: Color { _buttonSecondaryHover }
    var primaryColor: Color { _primaryColor }
    var brandPrimary: Color { _brandPrimary }
    var brandPrimaryMuted: Color { _brandPrimaryMuted }
    var brandTintSurface: Color { _brandTintSurface }
    var shadowColor: Color { _shadowColor }
    var statusSuccess: Color { _statusSuccess }
    var statusError: Color { _statusError }
    var statusWarning: Color { _statusWarning }
    var statusInfo: Color { _statusInfo }
    var successTint: Color { _successTint }
    var errorTint: Color { _errorTint }
    var warningTint: Color { _warningTint }
    var deleteAction: Color { _deleteAction }
    var hoverOverlay: Color { _hoverOverlay }
    var surfaceMuted: Color { _surfaceMuted }
    var subtleBorder: Color { _subtleBorder }
    var surfaceOverlay: Color { _surfaceOverlay }
    var hudBackground: Color { _hudBackground }
    var scrim: Color { _scrim }
    var captureFill: Color { _captureFill }
    var captureLabelBackground: Color { _captureLabelBackground }
}
