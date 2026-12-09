//
//  TranslationPreferences.swift
//  QLexi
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
        static let ocrApiProvider = "ocrApiProvider"
        static let ocrRecognitionPreset = "ocrRecognitionPreset"
        static let ocrTranslationTargetLanguage = "ocrTranslationTargetLanguage"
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

    var apiProviderSelection: AIProviderSelection {
        get { apiProviderSelection(for: .generalTranslation) }
        nonmutating set { setApiProviderSelection(newValue, for: .generalTranslation) }
    }

    var apiProvider: AIProvider {
        get {
            switch apiProviderSelection {
            case .builtIn(let provider):
                return provider
            case .profile(let id):
                return AIProviderProfileStore.profile(id: id, defaults: defaults)?.aiProvider ?? .claude
            case .custom:
                return .claude
            }
        }
        nonmutating set { apiProviderSelection = .builtIn(newValue) }
    }

    func apiProviderSelection(for purpose: AIUsagePurpose) -> AIProviderSelection {
        switch purpose {
        case .generalTranslation:
            return AIProviderSelection.parse(defaults.string(forKey: Keys.apiProvider))
        case .ocrTranslation:
            if let raw = defaults.string(forKey: Keys.ocrApiProvider) {
                return AIProviderSelection.parse(raw)
            }
            return AIProviderSelection.parse(defaults.string(forKey: Keys.apiProvider))
        }
    }

    func setApiProviderSelection(_ selection: AIProviderSelection, for purpose: AIUsagePurpose) {
        defaults.set(selection.rawValue, forKey: providerSelectionKey(for: purpose))
    }

    private func providerSelectionKey(for purpose: AIUsagePurpose) -> String {
        switch purpose {
        case .generalTranslation:
            return Keys.apiProvider
        case .ocrTranslation:
            return Keys.ocrApiProvider
        }
    }

    var ocrRecognitionPreset: OCRRecognitionPreset {
        get { OCRRecognitionPreset.parse(defaults.string(forKey: Keys.ocrRecognitionPreset)) }
        nonmutating set { defaults.set(newValue.rawValue, forKey: Keys.ocrRecognitionPreset) }
    }

    var ocrTranslationTargetLanguage: String {
        get { nonEmptyString(for: Keys.ocrTranslationTargetLanguage) ?? "ko" }
        nonmutating set { defaults.set(newValue, forKey: Keys.ocrTranslationTargetLanguage) }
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
