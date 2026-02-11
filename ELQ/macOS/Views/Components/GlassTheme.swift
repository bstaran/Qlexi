import SwiftUI
import AppKit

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
}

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
}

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
}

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

// MARK: - Theme Provider Modifier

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

// MARK: - Accent Override Theme

private struct AccentOverrideTheme: ThemeColors {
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
}

struct ThemeProviderModifier: ViewModifier {
    @Environment(\.colorScheme) private var systemColorScheme
    @AppStorage("appThemeMode") private var appThemeMode = AppThemeMode.system.rawValue
    @AppStorage("accentColorHex") private var accentColorHex = "#268cf2"
    @AppStorage("compactMode") private var compactMode = false

    private var currentMode: AppThemeMode {
        AppThemeMode(rawValue: appThemeMode) ?? .system
    }

    private var effectiveColorScheme: ColorScheme {
        switch currentMode {
        case .system: return systemColorScheme
        case .light: return .light
        case .dark: return .dark
        }
    }

    private var accentColor: Color {
        Color(hex: accentColorHex) ?? Color(red: 38/255, green: 140/255, blue: 242/255)
    }

    func body(content: Content) -> some View {
        let baseTheme: AnyThemeColors = effectiveColorScheme == .dark
            ? AnyThemeColors(DarkThemeColors())
            : AnyThemeColors(LightThemeColors())

        content
            .environment(
                \.theme,
                AnyThemeColors(
                    AccentOverrideTheme(base: baseTheme, accentColor: accentColor)
                )
            )
            .environment(\.compactMode, compactMode)
            .preferredColorScheme(
                currentMode == .system ? nil : effectiveColorScheme
            )
    }
}

extension View {
    func withTheme() -> some View {
        modifier(ThemeProviderModifier())
    }
}

// MARK: - Legacy Glass Theme (Deprecated - Use @Environment(\.theme) instead)
@available(*, deprecated, message: "Use @Environment(\\.theme) instead for dynamic theme support")
struct GlassTheme {
    // Primary Color (#268cf2)
    static let primaryColor = Color(red: 38/255, green: 140/255, blue: 242/255)

    // Background Colors (Dark Theme)
    static let windowBackground = Color(red: 16/255, green: 25/255, blue: 34/255)
    static let outerBackground = Color(red: 10/255, green: 12/255, blue: 18/255)
    static let windowBackgroundTranslucent = Color(red: 16/255, green: 25/255, blue: 34/255).opacity(0.6)
    static let glassPanelBackground = Color(red: 16/255, green: 25/255, blue: 34/255).opacity(0.75)
    static let cardBackground = Color(red: 24/255, green: 35/255, blue: 46/255).opacity(0.5)
    static let inputBackground = Color.black.opacity(0.3)
    static let footerBackground = Color.black.opacity(0.2)

    // Border Colors
    static let borderColor = Color.white.opacity(0.1)
    static let borderColorHover = Color.white.opacity(0.2)
    static let dividerColor = Color.white.opacity(0.05)

    // Text Colors
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.7)
    static let textTertiary = Color.white.opacity(0.5)
    static let textPlaceholder = Color.white.opacity(0.3)

    // Glow Effects
    static let glowBlue = Color(red: 38/255, green: 140/255, blue: 242/255).opacity(0.15)
    static let glowPurple = Color(red: 168/255, green: 85/255, blue: 247/255).opacity(0.1)

    // Button Colors
    static let buttonSecondaryBackground = Color.white.opacity(0.1)
    static let buttonSecondaryHover = Color.white.opacity(0.15)

    // Output/Insights Backgrounds
    static let outputBackground = Color.white.opacity(0.02)
    static let insightsBackground = Color.black.opacity(0.1)
}

// MARK: - Glass View Modifiers (Theme-aware)
extension View {
    func glassCard(cornerRadius: CGFloat = GlassRadius.large) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius))
    }

    func glassInput(cornerRadius: CGFloat = GlassRadius.medium) -> some View {
        modifier(GlassInputModifier(cornerRadius: cornerRadius))
    }

    func glassButton(cornerRadius: CGFloat = GlassRadius.small) -> some View {
        modifier(GlassButtonModifier(cornerRadius: cornerRadius))
    }
}

struct GlassCardModifier: ViewModifier {
    @Environment(\.theme) private var theme
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background(theme.cardBackground)
            .cornerRadius(cornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(theme.borderColor, lineWidth: 1)
            )
    }
}

struct GlassInputModifier: ViewModifier {
    @Environment(\.theme) private var theme
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background(theme.inputBackground)
            .cornerRadius(cornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(theme.borderColor, lineWidth: 1)
            )
    }
}

struct GlassButtonModifier: ViewModifier {
    @Environment(\.theme) private var theme
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        content
            .background(theme.buttonSecondaryBackground)
            .cornerRadius(cornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(theme.borderColor, lineWidth: 1)
            )
    }
}

// MARK: - Glass Button Styles (Theme-aware)
struct GlassPrimaryButtonStyle: ButtonStyle {
    @Environment(\.theme) private var theme
    var isDisabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.white)
            .background(
                RoundedRectangle(cornerRadius: GlassRadius.small)
                    .fill(isDisabled ? theme.primaryColor.opacity(0.5) : theme.primaryColor)
            )
            .opacity(configuration.isPressed ? 0.8 : 1.0)
            .shadow(color: theme.primaryColor.opacity(0.3), radius: configuration.isPressed ? 4 : 8, x: 0, y: 4)
    }
}

struct GlassSecondaryButtonStyle: ButtonStyle {
    @Environment(\.theme) private var theme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(theme.textPrimary)
            .background(
                RoundedRectangle(cornerRadius: GlassRadius.small)
                    .fill(configuration.isPressed ? theme.buttonSecondaryHover : theme.buttonSecondaryBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: GlassRadius.small)
                    .stroke(theme.borderColor, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.9 : 1.0)
    }
}

// MARK: - Footer Icon Button (Theme-aware)
struct FooterIconButton: View {
    @Environment(\.theme) private var theme
    let icon: String
    let label: String
    var action: () -> Void = {}

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 11))
                Text(label)
                    .font(.system(size: 11, weight: .medium))
            }
            .foregroundColor(theme.textSecondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isHovered ? theme.buttonSecondaryHover : theme.buttonSecondaryBackground)
            .cornerRadius(GlassRadius.small)
            .overlay(
                RoundedRectangle(cornerRadius: GlassRadius.small)
                    .stroke(theme.borderColor, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - Color Hex Extension

extension Color {
    init?(hex: String) {
        var hexSanitized = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        hexSanitized = hexSanitized.replacingOccurrences(of: "#", with: "")
        guard hexSanitized.count == 6 else { return nil }
        var rgbValue: UInt64 = 0
        Scanner(string: hexSanitized).scanHexInt64(&rgbValue)
        self.init(
            red: Double((rgbValue & 0xFF0000) >> 16) / 255.0,
            green: Double((rgbValue & 0x00FF00) >> 8) / 255.0,
            blue: Double(rgbValue & 0x0000FF) / 255.0
        )
    }

    var hexString: String {
        guard let components = NSColor(self).usingColorSpace(.deviceRGB) else {
            return "#268cf2"
        }
        let r = Int(components.redComponent * 255)
        let g = Int(components.greenComponent * 255)
        let b = Int(components.blueComponent * 255)
        return String(format: "#%02x%02x%02x", r, g, b)
    }
}
