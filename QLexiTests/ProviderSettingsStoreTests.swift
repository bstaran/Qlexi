//
//  ProviderSettingsStoreTests.swift
//  QLexiTests
//

@testable import QLexi
import XCTest

final class ProviderSettingsStoreTests: XCTestCase {
    // MARK: - Properties

    private var testDefaults: UserDefaults!
    private let suiteName = "com.qlexi.test.providerSettings.\(UUID().uuidString)"

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        testDefaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
    }

    override func tearDown() async throws {
        // UserDefaults 정리
        testDefaults.removePersistentDomain(forName: suiteName)

        testDefaults = nil
        try await super.tearDown()
    }

    // MARK: - API Key Tests

    func testSetAndGetApiKey() throws {
        let provider = AIProvider.claude
        let keychain = InMemoryKeychainStore()

        let saveResult = ProviderSettingsStore.setApiKey(
            "test-key-123",
            for: provider,
            defaults: testDefaults,
            keychain: keychain
        )
        try saveResult.get()
        let loaded = ProviderSettingsStore.apiKey(for: provider, keychain: keychain)

        XCTAssertEqual(loaded, "test-key-123")
    }

    func testSetEmptyApiKeyDeletesFromKeychain() throws {
        let provider = AIProvider.openai
        let keychain = InMemoryKeychainStore()

        let initialSaveResult = ProviderSettingsStore.setApiKey(
            "some-key",
            for: provider,
            defaults: testDefaults,
            keychain: keychain
        )
        try initialSaveResult.get()

        let deleteResult = ProviderSettingsStore.setApiKey(
            "",
            for: provider,
            defaults: testDefaults,
            keychain: keychain
        )
        try deleteResult.get()

        let loaded = ProviderSettingsStore.apiKey(for: provider, keychain: keychain)
        XCTAssertEqual(loaded, "")
    }

    func testApiKeyIgnoresPlaintextUserDefaults() {
        let provider = AIProvider.gemini
        let keychainKey = "apiKey.\(provider.rawValue)"
        let keychain = InMemoryKeychainStore()
        testDefaults.set("plaintext-key", forKey: keychainKey)

        let loaded = ProviderSettingsStore.apiKey(for: provider, keychain: keychain)

        XCTAssertEqual(loaded, "")
    }

    func testApiKeyReturnsEmptyWhenNotSet() {
        let provider = AIProvider.ollama
        let loaded = ProviderSettingsStore.apiKey(
            for: provider,
            keychain: InMemoryKeychainStore()
        )
        XCTAssertEqual(loaded, "")
    }

    func testSetApiKeyFailureDoesNotWritePlaintextFallback() {
        let provider = AIProvider.gemini
        let defaultsKey = "apiKey.\(provider.rawValue)"
        testDefaults.set("stale-plaintext-key", forKey: defaultsKey)

        let result = ProviderSettingsStore.setApiKey(
            "sensitive-key",
            for: provider,
            defaults: testDefaults,
            keychain: FailingKeychainStore()
        )

        guard case .failure = result else {
            return XCTFail("Expected secure storage failure")
        }
        XCTAssertNil(testDefaults.string(forKey: defaultsKey))
    }

    // MARK: - Model Name Tests

    func testSetAndGetModelName() {
        let provider = AIProvider.claude
        ProviderSettingsStore.setModelName("claude-3-opus", for: provider, defaults: testDefaults)

        let loaded = ProviderSettingsStore.modelName(for: provider, defaults: testDefaults)
        XCTAssertEqual(loaded, "claude-3-opus")
    }

    func testModelNameReturnsNilWhenNotSet() {
        let loaded = ProviderSettingsStore.modelName(for: .openai, defaults: testDefaults)
        XCTAssertNil(loaded)
    }

    func testOCRModelNameFallsBackToGeneralModelWhenUnset() {
        ProviderSettingsStore.setModelName(
            "claude-sonnet",
            for: .claude,
            purpose: .generalTranslation,
            defaults: testDefaults
        )

        let loaded = ProviderSettingsStore.modelName(
            for: .claude,
            purpose: .ocrTranslation,
            defaults: testDefaults
        )
        XCTAssertEqual(loaded, "claude-sonnet")
    }

    func testOCRModelNameIsIndependentOfGeneralModel() {
        ProviderSettingsStore.setModelName(
            "general-model",
            for: .claude,
            purpose: .generalTranslation,
            defaults: testDefaults
        )
        ProviderSettingsStore.setModelName(
            "ocr-model",
            for: .claude,
            purpose: .ocrTranslation,
            defaults: testDefaults
        )

        XCTAssertEqual(
            ProviderSettingsStore.modelName(for: .claude, purpose: .generalTranslation, defaults: testDefaults),
            "general-model"
        )
        XCTAssertEqual(
            ProviderSettingsStore.modelName(for: .claude, purpose: .ocrTranslation, defaults: testDefaults),
            "ocr-model"
        )
    }

    // MARK: - Custom Base URL Tests

    func testSetAndGetCustomBaseURL() {
        let provider = AIProvider.ollama
        ProviderSettingsStore.setCustomBaseURL("http://localhost:11434", for: provider, defaults: testDefaults)

        let loaded = ProviderSettingsStore.customBaseURL(for: provider, defaults: testDefaults)
        XCTAssertEqual(loaded, "http://localhost:11434")
    }

    func testCustomBaseURLReturnsEmptyWhenNotSet() {
        let loaded = ProviderSettingsStore.customBaseURL(for: .claude, defaults: testDefaults)
        XCTAssertEqual(loaded, "")
    }

    // MARK: - Connection Status Tests

    func testSetConnectedStoresConnectionStatusPerProvider() {
        ProviderSettingsStore.setConnected(true, for: .openai, defaults: testDefaults)

        XCTAssertTrue(ProviderSettingsStore.isConnected(for: .openai, defaults: testDefaults))
        XCTAssertFalse(ProviderSettingsStore.isConnected(for: .claude, defaults: testDefaults))
    }

    // MARK: - Migration Tests

    func testMigrateLegacySettingsMovesApiKey() {
        let provider = AIProvider.claude
        let keychainKey = "apiKey.\(provider.rawValue)"
        let keychain = InMemoryKeychainStore()

        testDefaults.set("legacy-api-key", forKey: "apiKey")

        ProviderSettingsStore.migrateLegacySettingsIfNeeded(
            for: provider,
            defaults: testDefaults,
            keychain: keychain
        )

        XCTAssertTrue(testDefaults.bool(forKey: "providerSettingsMigration.v1"))
        XCTAssertEqual(keychain.load(for: keychainKey), "legacy-api-key")
        XCTAssertNil(testDefaults.string(forKey: keychainKey))
        XCTAssertNil(testDefaults.string(forKey: "apiKey"))
    }

    func testMigrateLegacySettingsOnlyOnce() {
        let provider = AIProvider.claude
        let keychainKey = "apiKey.\(provider.rawValue)"
        let keychain = InMemoryKeychainStore()

        testDefaults.set("legacy-key", forKey: "apiKey")

        ProviderSettingsStore.migrateLegacySettingsIfNeeded(
            for: provider,
            defaults: testDefaults,
            keychain: keychain
        )

        testDefaults.set("new-legacy-key", forKey: "apiKey")
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(
            for: provider,
            defaults: testDefaults,
            keychain: keychain
        )

        XCTAssertTrue(testDefaults.bool(forKey: "providerSettingsMigration.v1"))
        XCTAssertEqual(keychain.load(for: keychainKey), "legacy-key")
    }

    func testMigrateApiKeyFromUserDefaultsToKeychain() {
        let provider = AIProvider.openai
        let keychainKey = "apiKey.\(provider.rawValue)"
        let keychain = InMemoryKeychainStore()

        testDefaults.set(true, forKey: "providerSettingsMigration.v1")
        testDefaults.set("ud-api-key", forKey: keychainKey)

        ProviderSettingsStore.migrateLegacySettingsIfNeeded(
            for: provider,
            defaults: testDefaults,
            keychain: keychain
        )

        XCTAssertEqual(keychain.load(for: keychainKey), "ud-api-key")
        XCTAssertNil(testDefaults.string(forKey: keychainKey))
    }

    func testFailedKeychainMigrationRemainsPendingForRetry() {
        let provider = AIProvider.openai
        let defaultsKey = "apiKey.\(provider.rawValue)"
        let migrationKey = "providerSettingsMigration.keychain.v1.\(provider.rawValue)"
        testDefaults.set(true, forKey: "providerSettingsMigration.v1")
        testDefaults.set("legacy-plaintext-key", forKey: defaultsKey)

        ProviderSettingsStore.migrateLegacySettingsIfNeeded(
            for: provider,
            defaults: testDefaults,
            keychain: FailingKeychainStore()
        )

        XCTAssertFalse(testDefaults.bool(forKey: migrationKey))
        XCTAssertEqual(testDefaults.string(forKey: defaultsKey), "legacy-plaintext-key")
    }

    // MARK: - Provider Isolation Tests

    func testDifferentProvidersHaveIndependentKeys() throws {
        let keychain = InMemoryKeychainStore()

        let claudeSaveResult = ProviderSettingsStore.setApiKey(
            "claude-key",
            for: .claude,
            defaults: testDefaults,
            keychain: keychain
        )
        try claudeSaveResult.get()

        let openAISaveResult = ProviderSettingsStore.setApiKey(
            "openai-key",
            for: .openai,
            defaults: testDefaults,
            keychain: keychain
        )
        try openAISaveResult.get()

        let claudeLoaded = ProviderSettingsStore.apiKey(for: .claude, keychain: keychain)
        let openaiLoaded = ProviderSettingsStore.apiKey(for: .openai, keychain: keychain)

        XCTAssertEqual(claudeLoaded, "claude-key")
        XCTAssertEqual(openaiLoaded, "openai-key")
    }

    func testDifferentProvidersHaveIndependentModelNames() {
        ProviderSettingsStore.setModelName("claude-model", for: .claude, defaults: testDefaults)
        ProviderSettingsStore.setModelName("gpt-model", for: .openai, defaults: testDefaults)

        XCTAssertEqual(ProviderSettingsStore.modelName(for: .claude, defaults: testDefaults), "claude-model")
        XCTAssertEqual(ProviderSettingsStore.modelName(for: .openai, defaults: testDefaults), "gpt-model")
    }

    // MARK: - OpenRouter Options

    func testOpenRouterRoutingModePersists() {
        ProviderSettingsStore.setOpenRouterRoutingMode(.nitro, defaults: testDefaults)
        XCTAssertEqual(ProviderSettingsStore.openRouterRoutingMode(defaults: testDefaults), .nitro)
    }

    func testOpenRouterPreferredProvidersPersist() {
        ProviderSettingsStore.setOpenRouterPreferredProviders(
            ["groq", "cerebras"],
            defaults: testDefaults
        )
        XCTAssertEqual(
            ProviderSettingsStore.openRouterPreferredProviders(defaults: testDefaults),
            ["groq", "cerebras"]
        )

        let options = ProviderSettingsStore.openRouterOptions(defaults: testDefaults)
        XCTAssertEqual(options.preferredProviders, ["groq", "cerebras"])
    }

    // MARK: - Snapshot Load / Save Tests

    func testSnapshotSaveAndLoadRoundTripForOpenAI() throws {
        let keychain = InMemoryKeychainStore()
        let snapshot = ProviderSettingsSnapshot(
            provider: .openai,
            purpose: .ocrTranslation,
            apiKey: "sk-openai",
            modelName: "gpt-4o-mini",
            options: .openAI(reasoningEffort: "high")
        )

        try ProviderSettingsStore.save(snapshot, defaults: testDefaults, keychain: keychain).get()
        let loaded = ProviderSettingsStore.load(
            for: .openai,
            purpose: .ocrTranslation,
            defaults: testDefaults,
            keychain: keychain
        )

        XCTAssertEqual(loaded, snapshot)
        XCTAssertEqual(loaded.reasoningEffort, "high")
    }

    func testSnapshotSaveAndLoadRoundTripForXAI() throws {
        let keychain = InMemoryKeychainStore()
        let snapshot = ProviderSettingsSnapshot(
            provider: .xai,
            purpose: .ocrTranslation,
            apiKey: "xai-test-key",
            modelName: "grok-4.3",
            options: .xAI(reasoningEffort: "low")
        )

        try ProviderSettingsStore.save(snapshot, defaults: testDefaults, keychain: keychain).get()
        let loaded = ProviderSettingsStore.load(
            for: .xai,
            purpose: .ocrTranslation,
            defaults: testDefaults,
            keychain: keychain
        )

        XCTAssertEqual(loaded, snapshot)
        XCTAssertEqual(loaded.reasoningEffort, "low")
    }

    func testSnapshotSaveAndLoadRoundTripForOpenRouter() throws {
        let keychain = InMemoryKeychainStore()
        let routing = OpenRouterRequestOptions(
            routingMode: .latency,
            preferredProviders: ["groq", "cerebras"]
        )
        let snapshot = ProviderSettingsSnapshot(
            provider: .openrouter,
            purpose: .generalTranslation,
            apiKey: "sk-or-test",
            modelName: "openai/gpt-5",
            options: .openRouter(options: routing, reasoningEffort: "medium")
        )

        try ProviderSettingsStore.save(snapshot, defaults: testDefaults, keychain: keychain).get()
        let loaded = ProviderSettingsStore.load(
            for: .openrouter,
            purpose: .generalTranslation,
            defaults: testDefaults,
            keychain: keychain
        )

        XCTAssertEqual(loaded, snapshot)
        XCTAssertEqual(loaded.openRouterOptions, routing)
        XCTAssertEqual(loaded.reasoningEffort, "medium")
    }

    func testSnapshotSaveAndLoadRoundTripForGeminiAndOllama() throws {
        let keychain = InMemoryKeychainStore()
        let geminiSnapshot = ProviderSettingsSnapshot(
            provider: .gemini,
            apiKey: "gm-key",
            modelName: "gemini-2.5-flash",
            options: .gemini(thinkingConfig: "auto")
        )
        try ProviderSettingsStore.save(geminiSnapshot, defaults: testDefaults, keychain: keychain).get()
        let loadedGemini = ProviderSettingsStore.load(for: .gemini, defaults: testDefaults, keychain: keychain)
        XCTAssertEqual(loadedGemini, geminiSnapshot)
        XCTAssertEqual(loadedGemini.geminiThinkingConfig, "auto")

        let ollamaSnapshot = ProviderSettingsSnapshot(
            provider: .ollama,
            apiKey: "",
            modelName: "qwen2.5:7b",
            customBaseURL: "http://127.0.0.1:11434",
            options: .none
        )
        try ProviderSettingsStore.save(ollamaSnapshot, defaults: testDefaults, keychain: keychain).get()
        let loadedOllama = ProviderSettingsStore.load(for: .ollama, defaults: testDefaults, keychain: keychain)
        XCTAssertEqual(loadedOllama, ollamaSnapshot)
    }

    func testSnapshotSaveFailureDoesNotOverwriteOtherSettings() {
        ProviderSettingsStore.setModelName("existing-model", for: .openai, defaults: testDefaults)
        ProviderSettingsStore.setReasoningEffort("low", for: .openai, defaults: testDefaults)

        let snapshot = ProviderSettingsSnapshot(
            provider: .openai,
            apiKey: "new-key",
            modelName: "new-model",
            options: .openAI(reasoningEffort: "high")
        )
        let result = ProviderSettingsStore.save(
            snapshot,
            defaults: testDefaults,
            keychain: FailingKeychainStore()
        )

        guard case .failure = result else {
            return XCTFail("Expected keychain failure")
        }
        XCTAssertEqual(ProviderSettingsStore.modelName(for: .openai, defaults: testDefaults), "existing-model")
        XCTAssertEqual(ProviderSettingsStore.reasoningEffort(for: .openai, defaults: testDefaults), "low")
    }

    func testSnapshotLoadRunsLegacyMigrationAutomatically() {
        let keychain = InMemoryKeychainStore()
        testDefaults.set("legacy-claude-key", forKey: "apiKey")
        testDefaults.set("legacy-model", forKey: "modelName")

        let loaded = ProviderSettingsStore.load(
            for: .claude,
            defaults: testDefaults,
            keychain: keychain
        )

        XCTAssertEqual(loaded.apiKey, "legacy-claude-key")
        XCTAssertEqual(loaded.modelName, "legacy-model")
        XCTAssertNil(testDefaults.string(forKey: "apiKey"))
    }
}

private struct FailingKeychainStore: KeychainStoring {
    private enum StorageError: Error {
        case unavailable
    }

    func save(_ value: String, for key: String) throws {
        throw StorageError.unavailable
    }

    func load(for key: String) throws -> String? {
        nil
    }

    func delete(for key: String) throws {
        throw StorageError.unavailable
    }
}

private final class InMemoryKeychainStore: KeychainStoring {
    private var values: [String: String] = [:]

    func save(_ value: String, for key: String) {
        values[key] = value
    }

    func load(for key: String) -> String? {
        values[key]
    }

    func delete(for key: String) {
        values.removeValue(forKey: key)
    }
}
