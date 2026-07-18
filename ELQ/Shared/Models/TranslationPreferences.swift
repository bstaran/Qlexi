//
//  TranslationPreferences.swift
//  ELQ
//

import Foundation

/// 번역 관련 UserDefaults 키를 한 interface 뒤에 모은다.
struct TranslationPreferences {
    enum Keys {
        static let sourceLanguage = "sourceLanguage"
        static let targetLanguage = "targetLanguage"
        static let enableStreaming = "enableStreaming"
        static let directPrimaryLanguage = "directPrimaryLanguage"
        static let directSecondaryLanguage = "directSecondaryLanguage"
        static let apiProvider = "apiProvider"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var sourceLanguage: String {
        get { nonEmptyString(for: Keys.sourceLanguage) ?? "auto" }
        nonmutating set { defaults.set(newValue, forKey: Keys.sourceLanguage) }
    }

    var targetLanguage: String {
        get { nonEmptyString(for: Keys.targetLanguage) ?? "en" }
        nonmutating set { defaults.set(newValue, forKey: Keys.targetLanguage) }
    }

    var enableStreaming: Bool {
        get {
            if defaults.object(forKey: Keys.enableStreaming) == nil {
                return true
            }
            return defaults.bool(forKey: Keys.enableStreaming)
        }
        nonmutating set { defaults.set(newValue, forKey: Keys.enableStreaming) }
    }

    var directPrimaryLanguage: String {
        get { defaults.string(forKey: Keys.directPrimaryLanguage) ?? "ko" }
        nonmutating set { defaults.set(newValue, forKey: Keys.directPrimaryLanguage) }
    }

    var directSecondaryLanguage: String {
        get { defaults.string(forKey: Keys.directSecondaryLanguage) ?? "en" }
        nonmutating set { defaults.set(newValue, forKey: Keys.directSecondaryLanguage) }
    }

    var apiProvider: AIProvider {
        get {
            let raw = defaults.string(forKey: Keys.apiProvider) ?? AIProvider.claude.rawValue
            return AIProvider(rawValue: raw) ?? .claude
        }
        nonmutating set { defaults.set(newValue.rawValue, forKey: Keys.apiProvider) }
    }

    func swapDirectLanguages() {
        let primary = directPrimaryLanguage
        directPrimaryLanguage = directSecondaryLanguage
        directSecondaryLanguage = primary
    }

    private func nonEmptyString(for key: String) -> String? {
        guard let value = defaults.string(forKey: key)?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !value.isEmpty else {
            return nil
        }
        return value
    }
}
