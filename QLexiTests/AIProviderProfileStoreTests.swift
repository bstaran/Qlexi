//
//  AIProviderProfileStoreTests.swift
//  QLexiTests
//

@testable import QLexi
import XCTest

final class AIProviderProfileStoreTests: XCTestCase {
    private var testDefaults: UserDefaults!
    private var suiteName: String!
    private var keychain: ProfileTestKeychainStore!

    override func setUp() {
        super.setUp()
        suiteName = "AIProviderProfileStoreTests.\(UUID().uuidString)"
        testDefaults = UserDefaults(suiteName: suiteName)!
        testDefaults.removePersistentDomain(forName: suiteName)
        keychain = ProfileTestKeychainStore()
    }

    override func tearDown() {
        testDefaults.removePersistentDomain(forName: suiteName)
        testDefaults = nil
        suiteName = nil
        keychain = nil
        super.tearDown()
    }

    func testUpsertAndMultipleProfilesForSameTemplate() throws {
        let fastOpenRouter = AIProviderProfile(
            name: "OpenRouter - DeepSeek",
            template: .openrouter,
            modelName: "deepseek/deepseek-chat",
            reasoningEffort: "low",
            openRouterRoutingMode: .nitro,
            openRouterPreferredProviders: ["groq", "cerebras"]
        )
        let qualityOpenRouter = AIProviderProfile(
            name: "OpenRouter - Claude",
            template: .openrouter,
            modelName: "anthropic/claude-sonnet-4",
            openRouterRoutingMode: .floor,
            openRouterPreferredProviders: ["anthropic"]
        )

        try AIProviderProfileStore.upsert(fastOpenRouter, defaults: testDefaults)
        try AIProviderProfileStore.upsert(qualityOpenRouter, defaults: testDefaults)

        let all = AIProviderProfileStore.all(defaults: testDefaults)
        XCTAssertEqual(all.count, 2)
        XCTAssertEqual(all[0].modelName, "deepseek/deepseek-chat")
        XCTAssertEqual(all[0].openRouterOptions.routingMode, .nitro)
        XCTAssertEqual(all[0].openRouterOptions.preferredProviders, ["groq", "cerebras"])
        XCTAssertEqual(all[1].modelName, "anthropic/claude-sonnet-4")
        XCTAssertEqual(all[1].openRouterOptions.routingMode, .floor)
        XCTAssertEqual(all[1].openRouterOptions.preferredProviders, ["anthropic"])
    }

    func testUpsertRejectsEmptyNameDuplicateNameEmptyModelAndInvalidBaseURL() throws {
        let valid = AIProviderProfile(
            name: "Gemini Flash",
            template: .gemini,
            modelName: "gemini-2.5-flash"
        )
        try AIProviderProfileStore.upsert(valid, defaults: testDefaults)

        let emptyName = AIProviderProfile(name: "   ", template: .claude, modelName: "claude-sonnet-4")
        XCTAssertThrowsError(try AIProviderProfileStore.upsert(emptyName, defaults: testDefaults)) { error in
            XCTAssertEqual(error as? AIProviderProfileStoreError, .emptyName)
        }

        let duplicateName = AIProviderProfile(name: "gemini flash", template: .openai, modelName: "gpt-5")
        XCTAssertThrowsError(try AIProviderProfileStore.upsert(duplicateName, defaults: testDefaults)) { error in
            XCTAssertEqual(error as? AIProviderProfileStoreError, .duplicateName)
        }

        let emptyModel = AIProviderProfile(name: "Claude", template: .claude, modelName: "  ")
        XCTAssertThrowsError(try AIProviderProfileStore.upsert(emptyModel, defaults: testDefaults)) { error in
            XCTAssertEqual(error as? AIProviderProfileStoreError, .emptyModel)
        }

        let badCustomURL = AIProviderProfile(
            name: "Bad Custom",
            template: .customOpenAI,
            modelName: "llama-3",
            baseURL: "not-a-url"
        )
        XCTAssertThrowsError(try AIProviderProfileStore.upsert(badCustomURL, defaults: testDefaults)) { error in
            XCTAssertEqual(error as? AIProviderProfileStoreError, .invalidBaseURL)
        }

        let badOllamaURL = AIProviderProfile(
            name: "Bad Ollama",
            template: .ollama,
            modelName: "qwen3:8b",
            baseURL: "file://localhost"
        )
        XCTAssertThrowsError(try AIProviderProfileStore.upsert(badOllamaURL, defaults: testDefaults)) { error in
            XCTAssertEqual(error as? AIProviderProfileStoreError, .invalidBaseURL)
        }
    }

    func testLatestAPIKeyPrefillsFromMostRecentProfileOfSameTemplate() throws {
        let older = AIProviderProfile(
            name: "OR Old",
            template: .openrouter,
            modelName: "openai/gpt-4o-mini",
            updatedAt: Date(timeIntervalSince1970: 100)
        )
        let newer = AIProviderProfile(
            name: "OR New",
            template: .openrouter,
            modelName: "anthropic/claude-sonnet-4",
            updatedAt: Date(timeIntervalSince1970: 200)
        )
        let otherTemplate = AIProviderProfile(
            name: "Claude Main",
            template: .claude,
            modelName: "claude-sonnet-4",
            updatedAt: Date(timeIntervalSince1970: 300)
        )

        try AIProviderProfileStore.upsert(older, defaults: testDefaults)
        try AIProviderProfileStore.upsert(newer, defaults: testDefaults)
        try AIProviderProfileStore.upsert(otherTemplate, defaults: testDefaults)

        _ = AIProviderProfileStore.setApiKey("sk-or-old", for: older.id, keychain: keychain)
        _ = AIProviderProfileStore.setApiKey("sk-or-new", for: newer.id, keychain: keychain)
        _ = AIProviderProfileStore.setApiKey("sk-ant-key", for: otherTemplate.id, keychain: keychain)

        XCTAssertEqual(
            AIProviderProfileStore.latestAPIKey(for: .openrouter, defaults: testDefaults, keychain: keychain),
            "sk-or-new"
        )
        XCTAssertEqual(
            AIProviderProfileStore.latestAPIKey(for: .claude, defaults: testDefaults, keychain: keychain),
            "sk-ant-key"
        )
        XCTAssertEqual(
            AIProviderProfileStore.latestAPIKey(for: .gemini, defaults: testDefaults, keychain: keychain),
            ""
        )
    }

    func testDeleteRemovesProfileKeychainKeyAndConnectionState() throws {
        let profile = AIProviderProfile(
            name: "OpenAI Mini",
            template: .openai,
            modelName: "gpt-5-mini"
        )
        try AIProviderProfileStore.upsert(profile, defaults: testDefaults)
        _ = AIProviderProfileStore.setApiKey("sk-secret", for: profile.id, keychain: keychain)
        AIProviderProfileStore.setConnected(true, id: profile.id, defaults: testDefaults)

        AIProviderProfileStore.delete(id: profile.id, defaults: testDefaults, keychain: keychain)

        XCTAssertNil(AIProviderProfileStore.profile(id: profile.id, defaults: testDefaults))
        XCTAssertEqual(AIProviderProfileStore.apiKey(for: profile.id, keychain: keychain), "")
        XCTAssertFalse(AIProviderProfileStore.isConnected(id: profile.id, defaults: testDefaults))
    }

    func testMigrateLegacySettingsPreservesBuiltInSplitModelsAndCustomProviders() throws {
        // Legacy built-in OpenRouter with different general & OCR models
        _ = ProviderSettingsStore.setApiKey("sk-or-legacy", for: .openrouter, defaults: testDefaults, keychain: keychain)
        ProviderSettingsStore.setModelName(
            "anthropic/claude-sonnet-4",
            for: .openrouter,
            purpose: .generalTranslation,
            defaults: testDefaults
        )
        ProviderSettingsStore.setModelName(
            "google/gemini-2.5-flash",
            for: .openrouter,
            purpose: .ocrTranslation,
            defaults: testDefaults
        )
        ProviderSettingsStore.setOpenRouterRoutingMode(.nitro, defaults: testDefaults)
        ProviderSettingsStore.setOpenRouterPreferredProviders(["groq"], defaults: testDefaults)
        ProviderSettingsStore.setConnected(true, for: .openrouter, defaults: testDefaults)

        // Legacy custom provider
        let custom = CustomOpenAIProvider(
            id: UUID(),
            name: "Groq Custom",
            baseURL: "https://api.groq.com/openai/v1",
            modelName: "llama-3.3-70b",
            reasoningEffort: nil,
            createdAt: Date(),
            updatedAt: Date()
        )
        try CustomOpenAIProviderStore.upsert(custom, defaults: testDefaults)
        _ = CustomOpenAIProviderStore.setApiKey("gsk-key", for: custom.id, keychain: keychain)

        testDefaults.set(AIProvider.openrouter.rawValue, forKey: TranslationPreferences.Keys.apiProvider)
        testDefaults.set(AIProvider.openrouter.rawValue, forKey: TranslationPreferences.Keys.ocrApiProvider)

        AIProviderProfileStore.migrateLegacySettingsIfNeeded(defaults: testDefaults, keychain: keychain)

        let profiles = AIProviderProfileStore.all(defaults: testDefaults)
        XCTAssertEqual(profiles.count, 3)

        let generalSelection = AIProviderSelection.parse(
            testDefaults.string(forKey: TranslationPreferences.Keys.apiProvider)
        )
        let ocrSelection = AIProviderSelection.parse(
            testDefaults.string(forKey: TranslationPreferences.Keys.ocrApiProvider)
        )

        guard case .profile(let generalID) = generalSelection,
              case .profile(let ocrID) = ocrSelection else {
            return XCTFail("Expected migrated selections to point to profiles")
        }

        let generalProfile = try XCTUnwrap(AIProviderProfileStore.profile(id: generalID, defaults: testDefaults))
        let ocrProfile = try XCTUnwrap(AIProviderProfileStore.profile(id: ocrID, defaults: testDefaults))
        XCTAssertEqual(generalProfile.modelName, "anthropic/claude-sonnet-4")
        XCTAssertEqual(ocrProfile.modelName, "google/gemini-2.5-flash")
        XCTAssertEqual(generalProfile.openRouterOptions.routingMode, .nitro)
        XCTAssertEqual(generalProfile.openRouterOptions.preferredProviders, ["groq"])
        XCTAssertEqual(AIProviderProfileStore.apiKey(for: generalID, keychain: keychain), "sk-or-legacy")
        XCTAssertEqual(AIProviderProfileStore.apiKey(for: ocrID, keychain: keychain), "sk-or-legacy")

        let migratedCustom = try XCTUnwrap(AIProviderProfileStore.profile(id: custom.id, defaults: testDefaults))
        XCTAssertEqual(migratedCustom.template, .customOpenAI)
        XCTAssertEqual(AIProviderProfileStore.apiKey(for: custom.id, keychain: keychain), "gsk-key")

        // Second call is idempotent
        AIProviderProfileStore.migrateLegacySettingsIfNeeded(defaults: testDefaults, keychain: keychain)
        XCTAssertEqual(AIProviderProfileStore.all(defaults: testDefaults).count, 3)
    }
}

private final class ProfileTestKeychainStore: KeychainStoring, @unchecked Sendable {
    private var storage: [String: String] = [:]

    func save(_ value: String, for key: String) throws {
        storage[key] = value
    }

    func load(for key: String) throws -> String? {
        storage[key]
    }

    func delete(for key: String) throws {
        storage.removeValue(forKey: key)
    }
}
