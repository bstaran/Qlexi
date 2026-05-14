import Foundation

struct ProviderSettingsStore {
    private enum LegacyKeys {
        static let apiKey = "apiKey"
        static let modelName = "modelName"
        static let customBaseURL = "customBaseURL"
    }

    private enum MigrationKeys {
        static let didMigrateLegacySettings = "providerSettingsMigration.v1"
        static let didMigrateToKeychain = "providerSettingsMigration.keychain.v1"
    }

    // MARK: - API Key (Keychain with UserDefaults fallback)

    static func apiKey(for provider: AIProvider, defaults: UserDefaults = .standard) -> String {
        let keychainKey = key("apiKey", provider: provider)

        // Try Keychain first
        if let keychainValue = try? KeychainManager.shared.load(for: keychainKey),
           !keychainValue.isEmpty {
            return keychainValue
        }

        // Fallback to UserDefaults
        return value(for: keychainKey, legacyKey: LegacyKeys.apiKey, defaults: defaults) ?? ""
    }

    static func setApiKey(_ value: String, for provider: AIProvider, defaults: UserDefaults = .standard) {
        let keychainKey = key("apiKey", provider: provider)

        do {
            if value.isEmpty {
                try KeychainManager.shared.delete(for: keychainKey)
            } else {
                try KeychainManager.shared.save(value, for: keychainKey)
            }
            // Remove from UserDefaults after successful Keychain save
            defaults.removeObject(forKey: keychainKey)
        } catch {
            // Fallback: save to UserDefaults if Keychain fails
            #if DEBUG
            print("[DEBUG] Keychain save failed, falling back to UserDefaults: \(error.localizedDescription)")
            #endif
            defaults.set(value, forKey: keychainKey)
        }
    }

    // MARK: - Model Name (UserDefaults)

    static func modelName(for provider: AIProvider, defaults: UserDefaults = .standard) -> String? {
        value(for: key("modelName", provider: provider), legacyKey: LegacyKeys.modelName, defaults: defaults)
    }

    static func setModelName(_ value: String, for provider: AIProvider, defaults: UserDefaults = .standard) {
        defaults.set(value, forKey: key("modelName", provider: provider))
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

    // MARK: - Connection Status (UserDefaults)

    static func isConnected(for provider: AIProvider, defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: connectionStatusKey(for: provider))
    }

    static func setConnected(_ value: Bool, for provider: AIProvider, defaults: UserDefaults = .standard) {
        defaults.set(value, forKey: connectionStatusKey(for: provider))
    }

    // MARK: - Codex CLI Path (UserDefaults)

    static func codexCLIPath(defaults: UserDefaults = .standard) -> String {
        codexCLIPath(defaults: defaults, candidatePaths: defaultCodexCLICandidatePaths())
    }

    static func storedCodexCLIPath(defaults: UserDefaults = .standard) -> String {
        defaults.string(forKey: key("codexCLIPath", provider: .codex)) ?? ""
    }

    static func codexCLIPath(defaults: UserDefaults = .standard, candidatePaths: [String]) -> String {
        let storedPath = storedCodexCLIPath(defaults: defaults)
        if storedPath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
            return storedPath
        }
        return firstExecutablePath(in: candidatePaths) ?? ""
    }

    static func setCodexCLIPath(_ value: String, defaults: UserDefaults = .standard) {
        defaults.set(value, forKey: key("codexCLIPath", provider: .codex))
    }

    static func isCodexConnected(defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: key("codexConnected", provider: .codex))
    }

    static func setCodexConnected(_ value: Bool, defaults: UserDefaults = .standard) {
        defaults.set(value, forKey: key("codexConnected", provider: .codex))
    }

    // MARK: - Migration

    static func migrateLegacySettingsIfNeeded(for provider: AIProvider, defaults: UserDefaults = .standard) {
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
        migrateApiKeyToKeychainIfNeeded(for: provider, defaults: defaults)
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
        defaults: UserDefaults
    ) {
        let migrationKey = "\(MigrationKeys.didMigrateToKeychain).\(provider.rawValue)"
        guard defaults.bool(forKey: migrationKey) == false else { return }

        let apiKeyKey = key("apiKey", provider: provider)
        guard let apiKeyValue = defaults.string(forKey: apiKeyKey), !apiKeyValue.isEmpty else {
            defaults.set(true, forKey: migrationKey)
            return
        }

        do {
            try KeychainManager.shared.save(apiKeyValue, for: apiKeyKey)
            defaults.removeObject(forKey: apiKeyKey)
            // Also clean up legacy key
            defaults.removeObject(forKey: LegacyKeys.apiKey)
        } catch {
            #if DEBUG
            print("[DEBUG] Keychain migration failed for \(provider.rawValue): \(error.localizedDescription)")
            #endif
        }

        defaults.set(true, forKey: migrationKey)
    }

    private static func connectionStatusKey(for provider: AIProvider) -> String {
        if provider == .codex {
            return key("codexConnected", provider: .codex)
        }
        return key("providerConnected", provider: provider)
    }

    private static func firstExecutablePath(in candidatePaths: [String]) -> String? {
        let fileManager = FileManager.default
        return candidatePaths.first { path in
            fileManager.isExecutableFile(atPath: path)
        }
    }

    private static func defaultCodexCLICandidatePaths() -> [String] {
        var paths: [String] = [
            "/opt/homebrew/bin/codex",
            "/usr/local/bin/codex",
            "/usr/bin/codex"
        ]

        paths.append(contentsOf: pathEnvironmentCandidates())

        var seen = Set<String>()
        return paths.filter { path in
            guard seen.contains(path) == false else { return false }
            seen.insert(path)
            return true
        }
    }

    private static func pathEnvironmentCandidates() -> [String] {
        let pathValue = ProcessInfo.processInfo.environment["PATH"] ?? ""
        return pathValue
            .split(separator: ":")
            .map { String($0) }
            .filter { $0.isEmpty == false }
            .map { URL(fileURLWithPath: $0).appendingPathComponent("codex").path }
    }

}
