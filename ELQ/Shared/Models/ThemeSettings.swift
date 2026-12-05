#if os(macOS)
import AppKit
#endif
import Foundation
import SwiftUI

// MARK: - App Appearance Mode

internal enum AppAppearanceMode: String, CaseIterable, Identifiable, Sendable {
    case system
    case light
    case dark

    internal var id: String { rawValue }

    internal var title: String {
        title(in: L10n.resolvedLanguage())
    }

    internal func title(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .system:
            return language.text(ko: "시스템", en: "System")
        case .light:
            return language.text(ko: "라이트", en: "Light")
        case .dark:
            return language.text(ko: "다크", en: "Dark")
        }
    }

    internal var colorScheme: ColorScheme? {
        switch self {
        case .system:
            return nil
        case .light:
            return .light
        case .dark:
            return .dark
        }
    }

    #if os(macOS)
    internal var nsAppearanceName: NSAppearance.Name? {
        switch self {
        case .system:
            return nil
        case .light:
            return .aqua
        case .dark:
            return .darkAqua
        }
    }
    #endif
}

// MARK: - App Accent Color

internal enum AppAccentColor: String, CaseIterable, Identifiable, Sendable {
    case teal
    case blue
    case indigo
    case purple
    case rose
    case orange
    case green
    case graphite

    internal var id: String { rawValue }

    internal var title: String {
        title(in: L10n.resolvedLanguage())
    }

    internal func title(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .teal:
            return language.text(ko: "청록", en: "Teal")
        case .blue:
            return language.text(ko: "파랑", en: "Blue")
        case .indigo:
            return language.text(ko: "남색", en: "Indigo")
        case .purple:
            return language.text(ko: "보라", en: "Purple")
        case .rose:
            return language.text(ko: "로즈", en: "Rose")
        case .orange:
            return language.text(ko: "주황", en: "Orange")
        case .green:
            return language.text(ko: "초록", en: "Green")
        case .graphite:
            return language.text(ko: "그래파이트", en: "Graphite")
        }
    }

    internal var color: Color {
        switch self {
        case .teal:
            return Color(red: 13 / 255, green: 148 / 255, blue: 136 / 255)
        case .blue:
            return Color(red: 37 / 255, green: 99 / 255, blue: 235 / 255)
        case .indigo:
            return Color(red: 79 / 255, green: 70 / 255, blue: 229 / 255)
        case .purple:
            return Color(red: 124 / 255, green: 58 / 255, blue: 237 / 255)
        case .rose:
            return Color(red: 225 / 255, green: 29 / 255, blue: 72 / 255)
        case .orange:
            return Color(red: 234 / 255, green: 88 / 255, blue: 12 / 255)
        case .green:
            return Color(red: 22 / 255, green: 163 / 255, blue: 74 / 255)
        case .graphite:
            return Color(red: 100 / 255, green: 116 / 255, blue: 139 / 255)
        }
    }
}

// MARK: - App Font Choice

internal enum AppFontChoice: Equatable, Hashable, Identifiable, Sendable {
    case system
    case rounded
    case serif
    case monospaced
    case custom(String)

    internal static let customPrefix = "custom:"
    internal static let presetCases: [AppFontChoice] = [
        .system,
        .rounded,
        .serif,
        .monospaced
    ]

    internal var id: String { rawValue }

    internal var rawValue: String {
        switch self {
        case .system:
            return "system"
        case .rounded:
            return "rounded"
        case .serif:
            return "serif"
        case .monospaced:
            return "monospaced"
        case let .custom(familyName):
            return "\(Self.customPrefix)\(familyName)"
        }
    }

    internal init(rawValue: String) {
        switch rawValue {
        case "system":
            self = .system
        case "rounded":
            self = .rounded
        case "serif":
            self = .serif
        case "monospaced":
            self = .monospaced
        default:
            if rawValue.hasPrefix(Self.customPrefix) {
                let family = String(rawValue.dropFirst(Self.customPrefix.count))
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                self = family.isEmpty ? .system : .custom(family)
            } else {
                self = .system
            }
        }
    }

    internal var displayName: String {
        displayName(in: L10n.resolvedLanguage())
    }

    internal func displayName(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .system:
            return language.text(ko: "시스템 기본", en: "System Default")
        case .rounded:
            return language.text(ko: "시스템 라운드", en: "System Rounded")
        case .serif:
            return language.text(ko: "시스템 세리프", en: "System Serif")
        case .monospaced:
            return language.text(ko: "시스템 고정폭", en: "System Monospaced")
        case let .custom(familyName):
            return familyName
        }
    }

    internal var systemDesign: Font.Design? {
        switch self {
        case .system:
            return .default
        case .rounded:
            return .rounded
        case .serif:
            return .serif
        case .monospaced:
            return .monospaced
        case .custom:
            return nil
        }
    }
}

// MARK: - Theme Settings

internal struct ThemeSettings: Equatable, Sendable {
    internal enum Keys {
        internal static let appearanceMode = "themeAppearanceMode"
        internal static let accentColor = "themeAccentColor"
        internal static let fontFamily = "themeFontFamily"
        internal static let fontSize = "themeFontSize"
        internal static let compactMode = "themeCompactMode"
    }

    internal static let defaultAppearanceMode: AppAppearanceMode = .system
    internal static let defaultAccentColor: AppAccentColor = .teal
    internal static let defaultFontChoice: AppFontChoice = .system
    internal static let defaultFontSize: Double = 13.0
    internal static let minFontSize: Double = 11.0
    internal static let maxFontSize: Double = 20.0
    internal static let fontSizeStep: Double = 1.0
    internal static let defaultCompactMode = false

    internal let appearanceMode: AppAppearanceMode
    internal let accentColor: AppAccentColor
    internal let fontChoice: AppFontChoice
    internal let fontSize: Double
    internal let compactMode: Bool

    internal static let `default` = ThemeSettings(
        appearanceMode: defaultAppearanceMode,
        accentColor: defaultAccentColor,
        fontChoice: defaultFontChoice,
        fontSize: defaultFontSize,
        compactMode: defaultCompactMode
    )

    internal init(
        appearanceMode: AppAppearanceMode,
        accentColor: AppAccentColor,
        fontChoice: AppFontChoice,
        fontSize: Double,
        compactMode: Bool
    ) {
        self.appearanceMode = appearanceMode
        self.accentColor = accentColor
        self.fontChoice = fontChoice
        self.fontSize = Self.clampedFontSize(fontSize)
        self.compactMode = compactMode
    }

    internal init(userDefaults: UserDefaults = .standard) {
        if let rawAppearance = userDefaults.string(forKey: Keys.appearanceMode),
           let mode = AppAppearanceMode(rawValue: rawAppearance) {
            appearanceMode = mode
        } else {
            appearanceMode = Self.defaultAppearanceMode
        }

        if let rawAccent = userDefaults.string(forKey: Keys.accentColor),
           let accent = AppAccentColor(rawValue: rawAccent) {
            accentColor = accent
        } else {
            accentColor = Self.defaultAccentColor
        }

        if let rawFont = userDefaults.string(forKey: Keys.fontFamily) {
            fontChoice = AppFontChoice(rawValue: rawFont)
        } else {
            fontChoice = Self.defaultFontChoice
        }

        if userDefaults.object(forKey: Keys.fontSize) == nil {
            fontSize = Self.defaultFontSize
        } else {
            fontSize = Self.clampedFontSize(userDefaults.double(forKey: Keys.fontSize))
        }

        if userDefaults.object(forKey: Keys.compactMode) == nil {
            compactMode = Self.defaultCompactMode
        } else {
            compactMode = userDefaults.bool(forKey: Keys.compactMode)
        }
    }

    internal var isDefault: Bool {
        self == Self.default
    }

    internal static func clampedFontSize(_ value: Double) -> Double {
        guard value.isFinite, value > 0 else {
            return defaultFontSize
        }
        return min(max(value.rounded(), minFontSize), maxFontSize)
    }

    internal static func reset(in userDefaults: UserDefaults = .standard) {
        userDefaults.set(defaultAppearanceMode.rawValue, forKey: Keys.appearanceMode)
        userDefaults.set(defaultAccentColor.rawValue, forKey: Keys.accentColor)
        userDefaults.set(defaultFontChoice.rawValue, forKey: Keys.fontFamily)
        userDefaults.set(defaultFontSize, forKey: Keys.fontSize)
        userDefaults.set(defaultCompactMode, forKey: Keys.compactMode)
    }
}
