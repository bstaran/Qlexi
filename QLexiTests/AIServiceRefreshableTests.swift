import XCTest
@testable import QLexi

final class AIServiceRefreshableTests: XCTestCase {

    private var providerKey: String!
    private var defaultsBackup: [String: Any?] = [:]
    private var keychainBackup: [String: String?] = [:]
    private var customKeychainKeysToCleanup: [String] = []

    private let providers: [AIProvider] = [.claude, .openai, .xai, .openrouter, .gemini, .ollama]
    private let customProvidersKey = "customOpenAIProviders.v1"

    override func setUp() {
        super.setUp()
        providerKey = "test.apiProvider.\(UUID().uuidString)"

        backupCurrentState()
        clearCurrentState()
    }

    override func tearDown() {
        restoreDefaults()
        restoreKeychain()

        cleanupCustomKeychain()
        providerKey = nil
        defaultsBackup.removeAll()
        keychainBackup.removeAll()
        customKeychainKeysToCleanup.removeAll()

        super.tearDown()
    }

    func testCreateAIServiceReturnsNilWhenAPIKeyMissingForOpenAI() {
        UserDefaults.standard.set(AIProvider.openai.rawValue, forKey: providerKey)
        ProviderSettingsStore.setApiKey("", for: .openai, defaults: .standard)

        let service = AIServiceHelper.createAIService(providerKey: providerKey)

        XCTAssertNil(service)
    }

    func testCreateAIServiceReturnsNilWhenAPIKeyMissingForXAI() {
        UserDefaults.standard.set(AIProvider.xai.rawValue, forKey: providerKey)
        ProviderSettingsStore.setApiKey("", for: .xai, defaults: .standard)

        let service = AIServiceHelper.createAIService(providerKey: providerKey)

        XCTAssertNil(service)
    }

    func testCreateAIServiceCreatesXAIProviderWhenAPIKeyExists() async {
        UserDefaults.standard.set(AIProvider.xai.rawValue, forKey: providerKey)
        ProviderSettingsStore.setApiKey("xai-test-key", for: .xai, defaults: .standard)

        let service = AIServiceHelper.createAIService(providerKey: providerKey)

        XCTAssertNotNil(service)
        let provider = await service?.provider
        XCTAssertEqual(provider, .xai)
    }

    func testCreateAIServiceAllowsOllamaWithoutAPIKey() async {
        UserDefaults.standard.set(AIProvider.ollama.rawValue, forKey: providerKey)
        ProviderSettingsStore.setApiKey("", for: .ollama, defaults: .standard)

        let service = AIServiceHelper.createAIService(providerKey: providerKey)

        XCTAssertNotNil(service)
        let provider = await service?.provider
        XCTAssertEqual(provider, .ollama)
    }

    func testCreateAIServiceFallsBackToClaudeForInvalidProviderKey() async {
        UserDefaults.standard.set("invalid-provider", forKey: providerKey)
        ProviderSettingsStore.setApiKey("claude-test-key", for: .claude, defaults: .standard)

        let service = AIServiceHelper.createAIService(providerKey: providerKey)

        XCTAssertNotNil(service)
        let provider = await service?.provider
        XCTAssertEqual(provider, .claude)
    }

    func testCreateAIServiceIgnoresInvalidCustomBaseURLButStillCreatesServiceWhenKeyExists() async {
        UserDefaults.standard.set(AIProvider.openai.rawValue, forKey: providerKey)
        ProviderSettingsStore.setApiKey("openai-test-key", for: .openai, defaults: .standard)
        ProviderSettingsStore.setCustomBaseURL("not a valid url", for: .openai, defaults: .standard)

        let service = AIServiceHelper.createAIService(providerKey: providerKey)

        XCTAssertNotNil(service)
        let provider = await service?.provider
        XCTAssertEqual(provider, .openai)
    }

    func testCreateAIServiceReturnsNilWhenCustomProviderNotFound() {
        let id = UUID()
        UserDefaults.standard.set("custom:\(id.uuidString.lowercased())", forKey: providerKey)

        let service = AIServiceHelper.createAIService(providerKey: providerKey)

        XCTAssertNil(service)
    }

    func testCreateAIServiceReturnsNilWhenCustomProviderBaseURLInvalid() throws {
        let id = UUID()
        let provider = CustomOpenAIProvider(
            id: id,
            name: "Bad Provider",
            baseURL: "notaurl",
            modelName: "gpt-4o-mini",
            createdAt: Date(timeIntervalSince1970: 0),
            updatedAt: Date(timeIntervalSince1970: 0)
        )
        let data = try JSONEncoder().encode([provider])
        UserDefaults.standard.set(data, forKey: customProvidersKey)
        UserDefaults.standard.set("custom:\(id.uuidString.lowercased())", forKey: providerKey)

        let service = AIServiceHelper.createAIService(providerKey: providerKey)

        XCTAssertNil(service)
    }

    func testCreateAIServiceAllowsEmptyAPIKeyForCustomProvider() async throws {
        let id = UUID()
        let provider = CustomOpenAIProvider(
            id: id,
            name: "Test Provider",
            baseURL: "https://example.com/v1",
            modelName: "gpt-4o-mini",
            createdAt: Date(),
            updatedAt: Date()
        )
        try CustomOpenAIProviderStore.upsert(provider, defaults: .standard)
        _ = CustomOpenAIProviderStore.setApiKey("", for: id, keychain: KeychainManager.shared)
        customKeychainKeysToCleanup.append("apiKey.custom.\(id.uuidString)")

        UserDefaults.standard.set("custom:\(id.uuidString.lowercased())", forKey: providerKey)

        let service = AIServiceHelper.createAIService(providerKey: providerKey)

        XCTAssertNotNil(service)
        let serviceProvider = await service?.provider
        XCTAssertEqual(serviceProvider, .openai)
    }

    func testCreateAIServiceAllowsEmptyAPIKeyForOpenAIWhenCustomBaseURLSet() async {
        UserDefaults.standard.set(AIProvider.openai.rawValue, forKey: providerKey)
        ProviderSettingsStore.setApiKey("", for: .openai, defaults: .standard)
        ProviderSettingsStore.setCustomBaseURL("https://example.com/v1", for: .openai, defaults: .standard)

        let service = AIServiceHelper.createAIService(providerKey: providerKey)

        XCTAssertNotNil(service)
        let provider = await service?.provider
        XCTAssertEqual(provider, .openai)
    }

    func testCreateAIServiceUsesPurposeSpecificProviderSelection() async {
        let preferences = TranslationPreferences(defaults: .standard)
        preferences.setApiProviderSelection(.builtIn(.claude), for: .generalTranslation)
        preferences.setApiProviderSelection(.builtIn(.gemini), for: .ocrTranslation)
        ProviderSettingsStore.setApiKey("claude-test-key", for: .claude, defaults: .standard)
        ProviderSettingsStore.setApiKey("gemini-test-key", for: .gemini, defaults: .standard)

        let generalService = AIServiceHelper.createAIService(
            preferences: preferences,
            purpose: .generalTranslation
        )
        let ocrService = AIServiceHelper.createAIService(
            preferences: preferences,
            purpose: .ocrTranslation
        )

        let generalProvider = await generalService?.provider
        let ocrProvider = await ocrService?.provider
        XCTAssertEqual(generalProvider, .claude)
        XCTAssertEqual(ocrProvider, .gemini)
    }

    func testCreateAIServiceCreatesOpenRouterServiceFromProfile() async throws {
        let profile = AIProviderProfile(
            name: "OR Fast",
            template: .openrouter,
            modelName: "deepseek/deepseek-chat",
            openRouterRoutingMode: .nitro,
            openRouterPreferredProviders: ["groq"]
        )
        try AIProviderProfileStore.upsert(profile)
        _ = AIProviderProfileStore.setApiKey("sk-or-test", for: profile.id)
        customKeychainKeysToCleanup.append("apiKey.profile.\(profile.id.uuidString)")

        UserDefaults.standard.set(AIProviderSelection.profile(profile.id).rawValue, forKey: providerKey)

        let service = AIServiceHelper.createAIService(providerKey: providerKey)

        XCTAssertNotNil(service)
        let provider = await service?.provider
        XCTAssertEqual(provider, .openrouter)
    }

    func testCreateAIServiceReturnsNilWhenProfileRequiresAPIKeyAndMissing() throws {
        let profile = AIProviderProfile(
            name: "Claude Missing Key",
            template: .claude,
            modelName: "claude-sonnet-4"
        )
        try AIProviderProfileStore.upsert(profile)
        UserDefaults.standard.set(AIProviderSelection.profile(profile.id).rawValue, forKey: providerKey)

        let service = AIServiceHelper.createAIService(providerKey: providerKey)

        XCTAssertNil(service)
    }

    // MARK: - State Backup Helpers

    private func backupCurrentState() {
        var keys: [String] = [
            providerKey,
            "apiKey",
            "modelName",
            "customBaseURL",
            customProvidersKey,
            "aiProviderProfiles.v1",
            "providerSettingsMigration.v1",
            TranslationPreferences.Keys.apiProvider,
            TranslationPreferences.Keys.ocrApiProvider
        ]

        for provider in providers {
            keys.append("apiKey.\(provider.rawValue)")
            keys.append("modelName.\(provider.rawValue)")
            keys.append("ocrModelName.\(provider.rawValue)")
            keys.append("customBaseURL.\(provider.rawValue)")
            keys.append("providerSettingsMigration.keychain.v1.\(provider.rawValue)")
        }

        for key in keys {
            defaultsBackup[key] = UserDefaults.standard.object(forKey: key)
        }

        for provider in providers {
            let keychainKey = "apiKey.\(provider.rawValue)"
            keychainBackup[keychainKey] = try? KeychainManager.shared.load(for: keychainKey)
        }
    }

    private func clearCurrentState() {
        for key in defaultsBackup.keys {
            UserDefaults.standard.removeObject(forKey: key)
        }

        for provider in providers {
            let keychainKey = "apiKey.\(provider.rawValue)"
            try? KeychainManager.shared.delete(for: keychainKey)
        }
    }

    private func restoreDefaults() {
        for (key, value) in defaultsBackup {
            if let value {
                UserDefaults.standard.set(value, forKey: key)
            } else {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
    }

    private func restoreKeychain() {
        for (key, value) in keychainBackup {
            if let value {
                try? KeychainManager.shared.save(value, for: key)
            } else {
                try? KeychainManager.shared.delete(for: key)
            }
        }
    }

    private func cleanupCustomKeychain() {
        for key in customKeychainKeysToCleanup {
            try? KeychainManager.shared.delete(for: key)
        }
    }
}
