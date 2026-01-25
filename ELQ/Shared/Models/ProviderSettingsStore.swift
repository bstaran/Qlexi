import Foundation

struct ProviderSettingsStore {
    private enum LegacyKeys {
        static let apiKey = "apiKey"
        static let modelName = "modelName"
        static let customBaseURL = "customBaseURL"
    }

    private enum MigrationKeys {
        static let didMigrateLegacySettings = "providerSettingsMigration.v1"
    }

    static func apiKey(for provider: AIProvider, defaults: UserDefaults = .standard) -> String {
        value(for: key("apiKey", provider: provider), legacyKey: LegacyKeys.apiKey, defaults: defaults) ?? ""
    }

    static func setApiKey(_ value: String, for provider: AIProvider, defaults: UserDefaults = .standard) {
        defaults.set(value, forKey: key("apiKey", provider: provider))
    }

    static func modelName(for provider: AIProvider, defaults: UserDefaults = .standard) -> String? {
        value(for: key("modelName", provider: provider), legacyKey: LegacyKeys.modelName, defaults: defaults)
    }

    static func setModelName(_ value: String, for provider: AIProvider, defaults: UserDefaults = .standard) {
        defaults.set(value, forKey: key("modelName", provider: provider))
    }

    static func customBaseURL(for provider: AIProvider, defaults: UserDefaults = .standard) -> String {
        value(for: key("customBaseURL", provider: provider), legacyKey: LegacyKeys.customBaseURL, defaults: defaults) ?? ""
    }

    static func setCustomBaseURL(_ value: String, for provider: AIProvider, defaults: UserDefaults = .standard) {
        defaults.set(value, forKey: key("customBaseURL", provider: provider))
    }

    static func migrateLegacySettingsIfNeeded(for provider: AIProvider, defaults: UserDefaults = .standard) {
        guard defaults.bool(forKey: MigrationKeys.didMigrateLegacySettings) == false else { return }
        migrate(legacyKey: LegacyKeys.apiKey, newKey: key("apiKey", provider: provider), defaults: defaults)
        migrate(legacyKey: LegacyKeys.modelName, newKey: key("modelName", provider: provider), defaults: defaults)
        migrate(legacyKey: LegacyKeys.customBaseURL, newKey: key("customBaseURL", provider: provider), defaults: defaults)
        defaults.set(true, forKey: MigrationKeys.didMigrateLegacySettings)
    }

    private static func key(_ prefix: String, provider: AIProvider) -> String {
        "\(prefix).\(provider.rawValue)"
    }

    private static func value(for key: String, legacyKey: String, defaults: UserDefaults) -> String? {
        if let value = defaults.string(forKey: key) {
            return value
        }
        guard defaults.bool(forKey: MigrationKeys.didMigrateLegacySettings) == false else { return nil }
        return defaults.string(forKey: legacyKey)
    }

    private static func migrate(legacyKey: String, newKey: String, defaults: UserDefaults) {
        guard defaults.object(forKey: newKey) == nil else { return }
        guard let legacyValue = defaults.object(forKey: legacyKey) else { return }
        defaults.set(legacyValue, forKey: newKey)
    }
}
