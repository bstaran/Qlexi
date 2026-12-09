import AppKit
import SwiftUI

// MARK: - App Appearance Synchronizer

internal enum AppAppearanceSynchronizer {
    @MainActor
    internal static func apply(_ mode: AppAppearanceMode, to application: NSApplication? = nil) {
        guard let application = application ?? NSApp else { return }
        if let appearanceName = mode.nsAppearanceName {
            application.appearance = NSAppearance(named: appearanceName)
        } else {
            application.appearance = nil
        }

        // Clear any per-window appearance override so windows always inherit NSApp.appearance
        // (and macOS system appearance when NSApp.appearance is nil).
        for window in application.windows where shouldSyncAppearance(for: window) {
            if window.appearance != nil {
                window.appearance = nil
            }
        }
    }

    @MainActor
    internal static func shouldSyncAppearance(for window: NSWindow) -> Bool {
        window.contentViewController != nil
    }
}

// MARK: - Theme Provider Modifier

internal struct ThemeProviderModifier: ViewModifier {
    @AppStorage(ThemeSettings.Keys.appearanceMode)
    private var appearanceModeRaw = ThemeSettings.defaultAppearanceMode.rawValue

    @AppStorage(ThemeSettings.Keys.accentColor)
    private var accentColorRaw = ThemeSettings.defaultAccentColor.rawValue

    @AppStorage(ThemeSettings.Keys.fontFamily)
    private var fontFamilyRaw = ThemeSettings.defaultFontChoice.rawValue

    @AppStorage(ThemeSettings.Keys.fontSize)
    private var fontSize = ThemeSettings.defaultFontSize

    @AppStorage(ThemeSettings.Keys.compactMode)
    private var compactMode = ThemeSettings.defaultCompactMode

    @AppStorage(AppLanguage.storageKey)
    private var appLanguageRaw = AppLanguage.defaultLanguage.rawValue

    private var appearanceMode: AppAppearanceMode {
        AppAppearanceMode(rawValue: appearanceModeRaw) ?? ThemeSettings.defaultAppearanceMode
    }

    private var resolvedAppLanguage: ResolvedAppLanguage {
        (AppLanguage(rawValue: appLanguageRaw) ?? AppLanguage.defaultLanguage).resolved()
    }

    private var accentColor: AppAccentColor {
        AppAccentColor(rawValue: accentColorRaw) ?? ThemeSettings.defaultAccentColor
    }

    private var typography: ThemeTypography {
        ThemeTypography(
            fontChoice: AppFontChoice(rawValue: fontFamilyRaw),
            baseFontSize: fontSize
        )
    }

    private var themeColors: AnyThemeColors {
        AnyThemeColors(SystemThemeColors(accentColor: accentColor.color))
    }

    internal func body(content: Content) -> some View {
        content
            .environment(\.theme, themeColors)
            .environment(\.typography, typography)
            .environment(\.compactMode, compactMode)
            .environment(\.appLanguage, resolvedAppLanguage)
            .environment(\.locale, resolvedAppLanguage.locale)
            .onAppear {
                AppAppearanceSynchronizer.apply(appearanceMode)
            }
            .onChange(of: appearanceModeRaw) { _, _ in
                AppAppearanceSynchronizer.apply(appearanceMode)
            }
    }
}

// MARK: - View Theme Extension

internal extension View {
    func withTheme() -> some View {
        modifier(ThemeProviderModifier())
    }
}
