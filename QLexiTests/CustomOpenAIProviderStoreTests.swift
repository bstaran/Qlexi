//
//  CustomOpenAIProviderStoreTests.swift
//  QLexiTests
//

@testable import QLexi
import XCTest

final class CustomOpenAIProviderStoreTests: XCTestCase {
    // MARK: - Properties

    private var testDefaults: UserDefaults!
    private var keychain: InMemoryKeychainStore!
    private let suiteName = "com.qlexi.test.customOpenAIProviders.\(UUID().uuidString)"

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        testDefaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        keychain = InMemoryKeychainStore()
    }

    override func tearDown() async throws {
        testDefaults.removePersistentDomain(forName: suiteName)
        testDefaults = nil
        keychain = nil
        try await super.tearDown()
    }

    // MARK: - CRUD Tests

    func testUpsertAndLoad() throws {
        let provider = CustomOpenAIProvider(
            id: UUID(),
            name: "OpenRouter",
            baseURL: "https://openrouter.ai/api/v1",
            modelName: "openai/gpt-4o",
            createdAt: Date(timeIntervalSince1970: 1),
            updatedAt: Date(timeIntervalSince1970: 1)
        )
        try CustomOpenAIProviderStore.upsert(provider, defaults: testDefaults)
        XCTAssertEqual(CustomOpenAIProviderStore.all(defaults: testDefaults), [provider])
        XCTAssertEqual(CustomOpenAIProviderStore.provider(id: provider.id, defaults: testDefaults), provider)
    }

    func testDuplicateNameRejected() throws {
        let a = makeProvider(name: "Groq")
        let b = makeProvider(name: "groq")
        try CustomOpenAIProviderStore.upsert(a, defaults: testDefaults)
        XCTAssertThrowsError(try CustomOpenAIProviderStore.upsert(b, defaults: testDefaults)) { error in
            XCTAssertEqual(error as? CustomOpenAIProviderStoreError, .duplicateName)
        }
    }

    func testUpdateSameIdWithSameNameAllowed() throws {
        let id = UUID()
        var provider = makeProvider(id: id, name: "Groq")
        try CustomOpenAIProviderStore.upsert(provider, defaults: testDefaults)
        provider.modelName = "llama-3"
        provider.updatedAt = Date(timeIntervalSince1970: 2)
        try CustomOpenAIProviderStore.upsert(provider, defaults: testDefaults)
        XCTAssertEqual(CustomOpenAIProviderStore.provider(id: id, defaults: testDefaults), provider)
    }

    func testDeleteRemovesKeyAndConnection() throws {
        let provider = makeProvider(name: "Local")
        try CustomOpenAIProviderStore.upsert(provider, defaults: testDefaults)
        _ = CustomOpenAIProviderStore.setApiKey("k", for: provider.id, keychain: keychain)
        CustomOpenAIProviderStore.setConnected(true, id: provider.id, defaults: testDefaults)

        CustomOpenAIProviderStore.delete(id: provider.id, defaults: testDefaults, keychain: keychain)

        XCTAssertNil(CustomOpenAIProviderStore.provider(id: provider.id, defaults: testDefaults))
        XCTAssertEqual(CustomOpenAIProviderStore.apiKey(for: provider.id, keychain: keychain), "")
        XCTAssertFalse(CustomOpenAIProviderStore.isConnected(id: provider.id, defaults: testDefaults))
    }

    // MARK: - Validation Tests

    func testValidateBaseURLAcceptsHTTPS() {
        XCTAssertNotNil(CustomOpenAIProviderStore.validateBaseURL("https://openrouter.ai/api/v1"))
    }

    func testValidateBaseURLRejectsInvalid() {
        XCTAssertNil(CustomOpenAIProviderStore.validateBaseURL("notaurl"))
        XCTAssertNil(CustomOpenAIProviderStore.validateBaseURL("file://tmp"))
    }

    func testValidateBaseURLStripsChatCompletionsSuffix() {
        let url = CustomOpenAIProviderStore.validateBaseURL(
            "https://api.groq.com/openai/v1/chat/completions"
        )
        XCTAssertEqual(url?.absoluteString, "https://api.groq.com/openai/v1")
    }

    func testValidateBaseURLStripsTrailingSlash() {
        let url = CustomOpenAIProviderStore.validateBaseURL("https://openrouter.ai/api/v1/")
        XCTAssertEqual(url?.absoluteString, "https://openrouter.ai/api/v1")
    }

    func testUpsertNormalizesChatCompletionsBaseURL() throws {
        var provider = makeProvider(name: "Groq")
        provider.baseURL = "https://api.groq.com/openai/v1/chat/completions"
        try CustomOpenAIProviderStore.upsert(provider, defaults: testDefaults)
        let loaded = try XCTUnwrap(CustomOpenAIProviderStore.provider(id: provider.id, defaults: testDefaults))
        XCTAssertEqual(loaded.baseURL, "https://api.groq.com/openai/v1")
    }

    func testUpsertTrimsFields() throws {
        let provider = CustomOpenAIProvider(
            id: UUID(),
            name: "  OpenRouter  ",
            baseURL: "  https://openrouter.ai/api/v1  ",
            modelName: "  openai/gpt-4o  ",
            createdAt: Date(timeIntervalSince1970: 1),
            updatedAt: Date(timeIntervalSince1970: 1)
        )
        try CustomOpenAIProviderStore.upsert(provider, defaults: testDefaults)
        let loaded = try XCTUnwrap(CustomOpenAIProviderStore.all(defaults: testDefaults).first)
        XCTAssertEqual(loaded.name, "OpenRouter")
        XCTAssertEqual(loaded.baseURL, "https://openrouter.ai/api/v1")
        XCTAssertEqual(loaded.modelName, "openai/gpt-4o")
    }

    func testEmptyNameRejected() {
        let provider = makeProvider(name: "   ")
        XCTAssertThrowsError(try CustomOpenAIProviderStore.upsert(provider, defaults: testDefaults)) { error in
            XCTAssertEqual(error as? CustomOpenAIProviderStoreError, .emptyName)
        }
    }

    func testEmptyModelRejected() {
        var provider = makeProvider(name: "Groq")
        provider.modelName = "  "
        XCTAssertThrowsError(try CustomOpenAIProviderStore.upsert(provider, defaults: testDefaults)) { error in
            XCTAssertEqual(error as? CustomOpenAIProviderStoreError, .emptyModel)
        }
    }

    func testInvalidBaseURLRejected() {
        var provider = makeProvider(name: "Groq")
        provider.baseURL = "notaurl"
        XCTAssertThrowsError(try CustomOpenAIProviderStore.upsert(provider, defaults: testDefaults)) { error in
            XCTAssertEqual(error as? CustomOpenAIProviderStoreError, .invalidBaseURL)
        }
    }

    // MARK: - Reasoning Effort Tests

    func testUpsertPreservesReasoningEffort() throws {
        var provider = makeProvider(name: "OpenCodex")
        provider.reasoningEffort = "high"
        try CustomOpenAIProviderStore.upsert(provider, defaults: testDefaults)
        let loaded = try XCTUnwrap(
            CustomOpenAIProviderStore.provider(id: provider.id, defaults: testDefaults)
        )
        XCTAssertEqual(loaded.reasoningEffort, "high")
    }

    func testDecodesLegacyJSONWithoutReasoningEffort() throws {
        let id = UUID()
        let legacyJSON = """
        [{"id":"\(id.uuidString)","name":"OpenCodex","baseURL":"https://opencodex.example.com/v1",\
        "modelName":"codex-model","createdAt":1,"updatedAt":1}]
        """
        testDefaults.set(Data(legacyJSON.utf8), forKey: "customOpenAIProviders.v1")

        let loaded = try XCTUnwrap(CustomOpenAIProviderStore.provider(id: id, defaults: testDefaults))
        XCTAssertEqual(loaded.name, "OpenCodex")
        XCTAssertNil(loaded.reasoningEffort)
    }

    // MARK: - API Key Tests

    func testSetAndGetApiKey() throws {
        let provider = makeProvider(name: "Groq")
        try CustomOpenAIProviderStore.upsert(provider, defaults: testDefaults)
        let saveResult = CustomOpenAIProviderStore.setApiKey("secret-key", for: provider.id, keychain: keychain)
        try saveResult.get()
        XCTAssertEqual(CustomOpenAIProviderStore.apiKey(for: provider.id, keychain: keychain), "secret-key")
    }

    func testSetEmptyApiKeyDeletesFromKeychain() throws {
        let provider = makeProvider(name: "Groq")
        try CustomOpenAIProviderStore.upsert(provider, defaults: testDefaults)
        _ = CustomOpenAIProviderStore.setApiKey("secret-key", for: provider.id, keychain: keychain)
        _ = CustomOpenAIProviderStore.setApiKey("", for: provider.id, keychain: keychain)
        XCTAssertEqual(CustomOpenAIProviderStore.apiKey(for: provider.id, keychain: keychain), "")
    }

    // MARK: - Helpers

    private func makeProvider(
        id: UUID = UUID(),
        name: String
    ) -> CustomOpenAIProvider {
        CustomOpenAIProvider(
            id: id,
            name: name,
            baseURL: "https://openrouter.ai/api/v1",
            modelName: "openai/gpt-4o",
            createdAt: Date(timeIntervalSince1970: 1),
            updatedAt: Date(timeIntervalSince1970: 1)
        )
    }
}

private final class InMemoryKeychainStore: KeychainStoring {
    private var values: [String: String] = [:]

    func save(_ value: String, for key: String) throws {
        values[key] = value
    }

    func load(for key: String) throws -> String? {
        values[key]
    }

    func delete(for key: String) throws {
        values.removeValue(forKey: key)
    }
}
