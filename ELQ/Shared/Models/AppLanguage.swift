import Foundation
import SwiftUI

// MARK: - Resolved App Language

internal enum ResolvedAppLanguage: String, Equatable, Sendable {
    case korean
    case english

    nonisolated internal var locale: Locale {
        switch self {
        case .korean:
            return Locale(identifier: "ko_KR")
        case .english:
            return Locale(identifier: "en_US")
        }
    }

    nonisolated internal func text(ko: String, en: String) -> String {
        switch self {
        case .korean:
            return ko
        case .english:
            return en
        }
    }
}

// MARK: - App Language Setting

internal enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system
    case korean
    case english

    nonisolated internal static let storageKey = "appLanguage"
    nonisolated internal static let defaultLanguage: AppLanguage = .system

    nonisolated internal var id: String { rawValue }

    nonisolated internal func resolved(
        preferredLanguages: [String] = Locale.preferredLanguages
    ) -> ResolvedAppLanguage {
        switch self {
        case .korean:
            return .korean
        case .english:
            return .english
        case .system:
            let primary = preferredLanguages.first?.lowercased() ?? ""
            return primary.hasPrefix("ko") ? .korean : .english
        }
    }

    nonisolated internal func displayName(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .system:
            return language.text(ko: "시스템 기본값", en: "System Default")
        case .korean:
            return "한국어"
        case .english:
            return "English"
        }
    }

    nonisolated internal static func current(
        userDefaults: UserDefaults = .standard
    ) -> AppLanguage {
        guard let raw = userDefaults.string(forKey: storageKey),
              let language = AppLanguage(rawValue: raw) else {
            return defaultLanguage
        }
        return language
    }
}

// MARK: - Localization Helper

internal enum L10n {
    nonisolated internal static func resolvedLanguage(
        userDefaults: UserDefaults = .standard,
        preferredLanguages: [String] = Locale.preferredLanguages
    ) -> ResolvedAppLanguage {
        AppLanguage.current(userDefaults: userDefaults)
            .resolved(preferredLanguages: preferredLanguages)
    }

    nonisolated internal static func text(
        ko: String,
        en: String,
        language: ResolvedAppLanguage? = nil
    ) -> String {
        (language ?? resolvedLanguage()).text(ko: ko, en: en)
    }
}

// MARK: - App Language Environment Key

private struct AppLanguageKey: EnvironmentKey {
    static let defaultValue = L10n.resolvedLanguage()
}

internal extension EnvironmentValues {
    var appLanguage: ResolvedAppLanguage {
        get { self[AppLanguageKey.self] }
        set { self[AppLanguageKey.self] = newValue }
    }
}
