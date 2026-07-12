import SwiftUI

// MARK: - Theme Provider Modifier

struct ThemeProviderModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .environment(\.theme, AnyThemeColors(SystemThemeColors()))
            .environment(\.compactMode, false)
    }
}

// MARK: - View Theme Extension

extension View {
    func withTheme() -> some View {
        modifier(ThemeProviderModifier())
    }
}
