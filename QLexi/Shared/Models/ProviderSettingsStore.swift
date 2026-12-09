import Foundation
import OSLog

// MARK: - Provider Settings Store

struct ProviderSettingsStore {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "QLexi",
        category: "ProviderSettingsStore"
    )

    private enum LegacyKeys {
        static let apiKey = "apiKey"
        static let modelName = "modelName"
        static let customBaseURL = "customBaseURL"
    }

    private enum MigrationKeys {
        static let didMigrateLegacySettings = "providerSettingsMigration.v1"
        static let didMigrateToKeychain = "providerSettingsMigration.keychain.v1"
    }

    // MARK: - Snapshot Load / Save

    static func load(
        for provider: AIProvider,
        purpose: AIUsagePurpose = .generalTranslation,
        defaults: UserDefaults = .standard,
        keychain: any KeychainStoring = KeychainManager.shared
    ) -> ProviderSettingsSnapshot {
        migrateLegacySettingsIfNeeded(for: provider, defaults: defaults, keychain: keychain)

        let options: AIProviderOptions
        switch provider {
        case .openai:
            options = .openAI(
                reasoningEffort: reasoningEffort(for: provider, defaults: defaults)
            )
        case .xai:
            options = .xAI(
                reasoningEffort: reasoningEffort(for: provider, defaults: defaults)
            )
        case .openrouter:
            options = .openRouter(
                options: openRouterOptions(defaults: defaults),
                reasoningEffort: reasoningEffort(for: provider, defaults: defaults)
            )
        case .gemini:
            options = .gemini(
                thinkingConfig: thinkingConfig(for: provider, defaults: defaults)
            )
        case .claude, .ollama:
            options = .none
        }

        return ProviderSettingsSnapshot(
            provider: provider,
            purpose: purpose,
            apiKey: apiKey(for: provider, keychain: keychain),
            modelName: modelName(for: provider, purpose: purpose, defaults: defaults) ?? "",
            customBaseURL: customBaseURL(for: provider, defaults: defaults),
            options: options
        )
    }

    @discardableResult
    static func save(
        _ snapshot: ProviderSettingsSnapshot,
        defaults: UserDefaults = .standard,
        keychain: any KeychainStoring = KeychainManager.shared
    ) -> Result<Void, Error> {
        let keyResult = setApiKey(
            snapshot.apiKey,
            for: snapshot.provider,
            defaults: defaults,
            keychain: keychain
        )
        guard case .success = keyResult else {
            return keyResult
        }

        setModelName(
            snapshot.modelName,
            for: snapshot.provider,
            purpose: snapshot.purpose,
            defaults: defaults
        )

        if snapshot.provider == .ollama {
            setCustomBaseURL(snapshot.customBaseURL, for: snapshot.provider, defaults: defaults)
        }

        switch (snapshot.provider, snapshot.options) {
        case (.openai, .openAI(let effort)):
            setReasoningEffort(effort ?? "", for: .openai, defaults: defaults)
        case (.xai, .xAI(let effort)):
            setReasoningEffort(effort ?? "", for: .xai, defaults: defaults)
        case (.openrouter, .openRouter(let options, let effort)):
            setOpenRouterRoutingMode(options.routingMode, defaults: defaults)
            setOpenRouterPreferredProviders(options.preferredProviders, defaults: defaults)
            setReasoningEffort(effort ?? "", for: .openrouter, defaults: defaults)
        case (.gemini, .gemini(let thinking)):
            setThinkingConfig(thinking ?? "", for: .gemini, defaults: defaults)
        default:
            break
        }

        return .success(())
    }

    // MARK: - API Key (Keychain)

    static func apiKey(
        for provider: AIProvider,
        keychain: any KeychainStoring = KeychainManager.shared
    ) -> String {
        let keychainKey = key("apiKey", provider: provider)
        return (try? keychain.load(for: keychainKey)) ?? ""
    }

    @discardableResult
    static func setApiKey(
        _ value: String,
        for provider: AIProvider,
        defaults: UserDefaults = .standard,
        keychain: any KeychainStoring = KeychainManager.shared
    ) -> Result<Void, Error> {
        let keychainKey = key("apiKey", provider: provider)

        do {
            if value.isEmpty {
                try keychain.delete(for: keychainKey)
            } else {
                try keychain.save(value, for: keychainKey)
            }
            defaults.removeObject(forKey: keychainKey)
            return .success(())
        } catch {
            defaults.removeObject(forKey: keychainKey)
            logger.error("Keychain save failed: \(error.localizedDescription, privacy: .public)")
            return .failure(error)
        }
    }

    // MARK: - Model Name (UserDefaults)

    static func modelName(
        for provider: AIProvider,
        purpose: AIUsagePurpose = .generalTranslation,
        defaults: UserDefaults = .standard
    ) -> String? {
        switch purpose {
        case .generalTranslation:
            return value(
                for: key("modelName", provider: provider),
                legacyKey: LegacyKeys.modelName,
                defaults: defaults
            )
        case .ocrTranslation:
            if let ocrModel = defaults.string(forKey: key("ocrModelName", provider: provider)) {
                return ocrModel
            }
            return value(
                for: key("modelName", provider: provider),
                legacyKey: LegacyKeys.modelName,
                defaults: defaults
            )
        }
    }

    static func setModelName(
        _ value: String,
        for provider: AIProvider,
        purpose: AIUsagePurpose = .generalTranslation,
        defaults: UserDefaults = .standard
    ) {
        switch purpose {
        case .generalTranslation:
            defaults.set(value, forKey: key("modelName", provider: provider))
        case .ocrTranslation:
            defaults.set(value, forKey: key("ocrModelName", provider: provider))
        }
    }

    // MARK: - Custom Base URL (UserDefaults)

    static func customBaseURL(for provider: AIProvider, defaults: UserDefaults = .standard) -> String {
        value(
            for: key("customBaseURL", provider: provider),
            legacyKey: LegacyKeys.customBaseURL,
            defaults: defaults
        ) ?? ""
    }

    static func setCustomBaseURL(_ value: String, for provider: AIProvider, defaults: UserDefaults = .standard) {
        defaults.set(value, forKey: key("customBaseURL", provider: provider))
    }

    // MARK: - Reasoning Effort (UserDefaults)

    static func reasoningEffort(for provider: AIProvider, defaults: UserDefaults = .standard) -> String? {
        let raw = defaults.string(forKey: key("reasoningEffort", provider: provider)) ?? ""
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    static func setReasoningEffort(
        _ value: String,
        for provider: AIProvider,
        defaults: UserDefaults = .standard
    ) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            defaults.removeObject(forKey: key("reasoningEffort", provider: provider))
        } else {
            defaults.set(trimmed, forKey: key("reasoningEffort", provider: provider))
        }
    }

    // MARK: - Gemini Thinking Config (UserDefaults)

    static func thinkingConfig(for provider: AIProvider, defaults: UserDefaults = .standard) -> String? {
        let raw = defaults.string(forKey: key("thinkingConfig", provider: provider)) ?? ""
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    static func setThinkingConfig(
        _ value: String,
        for provider: AIProvider,
        defaults: UserDefaults = .standard
    ) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            defaults.removeObject(forKey: key("thinkingConfig", provider: provider))
        } else {
            defaults.set(trimmed, forKey: key("thinkingConfig", provider: provider))
        }
    }

    // MARK: - Connection Status (UserDefaults)

    static func isConnected(for provider: AIProvider, defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: connectionStatusKey(for: provider))
    }

    static func setConnected(_ value: Bool, for provider: AIProvider, defaults: UserDefaults = .standard) {
        defaults.set(value, forKey: connectionStatusKey(for: provider))
    }

    // MARK: - OpenRouter Options (UserDefaults)

    static func openRouterRoutingMode(
        defaults: UserDefaults = .standard
    ) -> OpenRouterRoutingMode {
        let raw = defaults.string(forKey: openRouterRoutingModeKey) ?? OpenRouterRoutingMode.balanced.rawValue
        return OpenRouterRoutingMode(rawValue: raw) ?? .balanced
    }

    static func setOpenRouterRoutingMode(
        _ mode: OpenRouterRoutingMode,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(mode.rawValue, forKey: openRouterRoutingModeKey)
    }

    static func openRouterPreferredProviders(
        defaults: UserDefaults = .standard
    ) -> [String] {
        let raw = defaults.string(forKey: openRouterPreferredProvidersKey) ?? ""
        return OpenRouterRequestOptions.preferredProviders(from: raw)
    }

    static func setOpenRouterPreferredProviders(
        _ providers: [String],
        defaults: UserDefaults = .standard
    ) {
        defaults.set(
            OpenRouterRequestOptions.preferredProvidersRaw(from: providers),
            forKey: openRouterPreferredProvidersKey
        )
    }

    static func openRouterOptions(
        defaults: UserDefaults = .standard
    ) -> OpenRouterRequestOptions {
        OpenRouterRequestOptions(
            routingMode: openRouterRoutingMode(defaults: defaults),
            preferredProviders: openRouterPreferredProviders(defaults: defaults)
        )
    }

    // MARK: - Migration

    static func migrateLegacySettingsIfNeeded(
        for provider: AIProvider,
        defaults: UserDefaults = .standard,
        keychain: any KeychainStoring = KeychainManager.shared
    ) {
        // Step 1: Legacy key migration (v1)
        if defaults.bool(forKey: MigrationKeys.didMigrateLegacySettings) == false {
            migrate(legacyKey: LegacyKeys.apiKey, newKey: key("apiKey", provider: provider), defaults: defaults)
            migrate(
                legacyKey: LegacyKeys.modelName,
                newKey: key("modelName", provider: provider),
                defaults: defaults
            )
            migrate(
                legacyKey: LegacyKeys.customBaseURL,
                newKey: key("customBaseURL", provider: provider),
                defaults: defaults
            )
            defaults.set(true, forKey: MigrationKeys.didMigrateLegacySettings)
        }

        // Step 2: Move API keys from UserDefaults to Keychain
        migrateApiKeyToKeychainIfNeeded(
            for: provider,
            defaults: defaults,
            keychain: keychain
        )
    }

    // MARK: - Private Methods

    nonisolated private static func key(_ prefix: String, provider: AIProvider) -> String {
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

    private static func migrateApiKeyToKeychainIfNeeded(
        for provider: AIProvider,
        defaults: UserDefaults,
        keychain: any KeychainStoring
    ) {
        let migrationKey = "\(MigrationKeys.didMigrateToKeychain).\(provider.rawValue)"
        guard defaults.bool(forKey: migrationKey) == false else { return }

        let apiKeyKey = key("apiKey", provider: provider)
        guard let apiKeyValue = defaults.string(forKey: apiKeyKey), !apiKeyValue.isEmpty else {
            defaults.set(true, forKey: migrationKey)
            return
        }

        do {
            try keychain.save(apiKeyValue, for: apiKeyKey)
            defaults.removeObject(forKey: apiKeyKey)
            defaults.removeObject(forKey: LegacyKeys.apiKey)
            defaults.set(true, forKey: migrationKey)
        } catch {
            logger.error("Keychain migration failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    private static func connectionStatusKey(for provider: AIProvider) -> String {
        key("providerConnected", provider: provider)
    }

    private static let openRouterRoutingModeKey = "openRouter.routingMode"
    private static let openRouterPreferredProvidersKey = "openRouter.preferredProviders"
}
