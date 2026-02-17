import SwiftUI
import AppKit

// MARK: - Theme Provider Modifier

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

// MARK: - View Theme Extension

extension View {
    func withTheme() -> some View {
        modifier(ThemeProviderModifier())
    }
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
        let nsColor = NSColor(self)
        if let components = nsColor.usingColorSpace(.sRGB)
            ?? nsColor.usingColorSpace(.deviceRGB) {
            let r = Int(components.redComponent * 255)
            let g = Int(components.greenComponent * 255)
            let b = Int(components.blueComponent * 255)
            return String(format: "#%02x%02x%02x", r, g, b)
        }
        let cgColor = nsColor.cgColor
        if let sRGB = CGColorSpace(name: CGColorSpace.sRGB),
           let converted = cgColor.converted(to: sRGB, intent: .defaultIntent, options: nil),
           let c = converted.components, c.count >= 3 {
            return String(format: "#%02x%02x%02x", Int(c[0] * 255), Int(c[1] * 255), Int(c[2] * 255))
        }
        return "#268cf2"
    }
}
