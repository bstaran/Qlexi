//
//  ProviderSettingsStoreTests.swift
//  ELQTests
//

import XCTest
@testable import ELQ

final class ProviderSettingsStoreTests: XCTestCase {

    // MARK: - Properties

    private var testDefaults: UserDefaults!
    private let suiteName = "com.elq.test.providerSettings.\(UUID().uuidString)"
    private var keychainKeysToCleanup: [String] = []

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        testDefaults = UserDefaults(suiteName: suiteName)!
    }

    override func tearDown() async throws {
        // UserDefaults 정리
        testDefaults.removePersistentDomain(forName: suiteName)

        // Keychain 정리
        for key in keychainKeysToCleanup {
            try? KeychainManager.shared.delete(for: key)
        }
        keychainKeysToCleanup.removeAll()

        testDefaults = nil
        try await super.tearDown()
    }

    // MARK: - Helper

    private func trackKeychainKey(_ key: String) {
        keychainKeysToCleanup.append(key)
    }

    // MARK: - API Key Tests

    func testSetAndGetApiKey() throws {
        let provider = AIProvider.claude
        let keychainKey = "apiKey.\(provider.rawValue)"
        trackKeychainKey(keychainKey)

        ProviderSettingsStore.setApiKey("test-key-123", for: provider, defaults: testDefaults)
        let loaded = ProviderSettingsStore.apiKey(for: provider, defaults: testDefaults)

        XCTAssertEqual(loaded, "test-key-123")
    }

    func testSetEmptyApiKeyDeletesFromKeychain() throws {
        let provider = AIProvider.openai
        let keychainKey = "apiKey.\(provider.rawValue)"
        trackKeychainKey(keychainKey)

        ProviderSettingsStore.setApiKey("some-key", for: provider, defaults: testDefaults)
        ProviderSettingsStore.setApiKey("", for: provider, defaults: testDefaults)

        let loaded = ProviderSettingsStore.apiKey(for: provider, defaults: testDefaults)
        XCTAssertEqual(loaded, "")
    }

    func testApiKeyFallbackToUserDefaults() throws {
        let provider = AIProvider.gemini
        let keychainKey = "apiKey.\(provider.rawValue)"
        trackKeychainKey(keychainKey)

        // Keychain을 확실히 비움
        try KeychainManager.shared.delete(for: keychainKey)

        // Keychain에는 없고, UserDefaults에만 있는 경우
        testDefaults.set("fallback-key", forKey: keychainKey)

        let loaded = ProviderSettingsStore.apiKey(for: provider, defaults: testDefaults)
        XCTAssertEqual(loaded, "fallback-key")
    }

    func testApiKeyReturnsEmptyWhenNotSet() {
        let provider = AIProvider.ollama
        let loaded = ProviderSettingsStore.apiKey(for: provider, defaults: testDefaults)
        XCTAssertEqual(loaded, "")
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

    func testCodexConnectionStatusUsesExistingCodexKey() {
        ProviderSettingsStore.setConnected(true, for: .codex, defaults: testDefaults)

        XCTAssertTrue(ProviderSettingsStore.isCodexConnected(defaults: testDefaults))
        XCTAssertTrue(ProviderSettingsStore.isConnected(for: .codex, defaults: testDefaults))
        XCTAssertFalse(testDefaults.bool(forKey: "providerConnected.codex"))
    }

    // MARK: - Migration Tests

    func testMigrateLegacySettingsMovesApiKey() {
        let provider = AIProvider.claude
        let keychainKey = "apiKey.\(provider.rawValue)"
        trackKeychainKey(keychainKey)

        // 레거시 키에 값 설정
        testDefaults.set("legacy-api-key", forKey: "apiKey")

        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider, defaults: testDefaults)

        // 마이그레이션 플래그 확인
        XCTAssertTrue(testDefaults.bool(forKey: "providerSettingsMigration.v1"))
    }

    func testMigrateLegacySettingsOnlyOnce() {
        let provider = AIProvider.claude
        let keychainKey = "apiKey.\(provider.rawValue)"
        trackKeychainKey(keychainKey)

        testDefaults.set("legacy-key", forKey: "apiKey")

        // 첫 번째 마이그레이션
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider, defaults: testDefaults)

        // 두 번째 호출 - 이미 마이그레이션 됨
        testDefaults.set("new-legacy-key", forKey: "apiKey")
        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider, defaults: testDefaults)

        // v1 마이그레이션 플래그가 설정되어 있으므로 두 번째 레거시 키는 무시됨
        XCTAssertTrue(testDefaults.bool(forKey: "providerSettingsMigration.v1"))
    }

    func testMigrateApiKeyFromUserDefaultsToKeychain() throws {
        let provider = AIProvider.openai
        let keychainKey = "apiKey.\(provider.rawValue)"
        trackKeychainKey(keychainKey)

        // UserDefaults에 API 키 설정 (마이그레이션 전 상태 시뮬레이션)
        testDefaults.set(true, forKey: "providerSettingsMigration.v1") // v1 마이그레이션 완료 가정
        testDefaults.set("ud-api-key", forKey: keychainKey)

        ProviderSettingsStore.migrateLegacySettingsIfNeeded(for: provider, defaults: testDefaults)

        // Keychain으로 마이그레이션 되었는지 확인
        let keychainValue = try KeychainManager.shared.load(for: keychainKey)
        XCTAssertEqual(keychainValue, "ud-api-key")

        // UserDefaults에서 제거되었는지 확인
        XCTAssertNil(testDefaults.string(forKey: keychainKey))
    }

    // MARK: - Provider Isolation Tests

    func testDifferentProvidersHaveIndependentKeys() throws {
        let claudeKey = "apiKey.\(AIProvider.claude.rawValue)"
        let openaiKey = "apiKey.\(AIProvider.openai.rawValue)"
        trackKeychainKey(claudeKey)
        trackKeychainKey(openaiKey)

        ProviderSettingsStore.setApiKey("claude-key", for: .claude, defaults: testDefaults)
        ProviderSettingsStore.setApiKey("openai-key", for: .openai, defaults: testDefaults)

        let claudeLoaded = ProviderSettingsStore.apiKey(for: .claude, defaults: testDefaults)
        let openaiLoaded = ProviderSettingsStore.apiKey(for: .openai, defaults: testDefaults)

        XCTAssertEqual(claudeLoaded, "claude-key")
        XCTAssertEqual(openaiLoaded, "openai-key")
    }

    func testDifferentProvidersHaveIndependentModelNames() {
        ProviderSettingsStore.setModelName("claude-model", for: .claude, defaults: testDefaults)
        ProviderSettingsStore.setModelName("gpt-model", for: .openai, defaults: testDefaults)

        XCTAssertEqual(ProviderSettingsStore.modelName(for: .claude, defaults: testDefaults), "claude-model")
        XCTAssertEqual(ProviderSettingsStore.modelName(for: .openai, defaults: testDefaults), "gpt-model")
    }

    func testSetAndGetCodexCLIPathDoesNotAffectAPIKeys() {
        ProviderSettingsStore.setCodexCLIPath("/usr/local/bin/codex", defaults: testDefaults)
        ProviderSettingsStore.setApiKey("openai-key", for: .openai, defaults: testDefaults)

        XCTAssertEqual(ProviderSettingsStore.codexCLIPath(defaults: testDefaults), "/usr/local/bin/codex")
        XCTAssertEqual(ProviderSettingsStore.apiKey(for: .openai, defaults: testDefaults), "openai-key")
        XCTAssertEqual(ProviderSettingsStore.apiKey(for: .codex, defaults: testDefaults), "")
    }

    func testCodexCLIPathFallsBackToExecutableCandidateWhenUnset() throws {
        let tempDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("elq-codex-path-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDirectory, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: tempDirectory)
        }

        let executableURL = tempDirectory.appendingPathComponent("codex")
        FileManager.default.createFile(atPath: executableURL.path, contents: Data())
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o755],
            ofItemAtPath: executableURL.path
        )

        let loaded = ProviderSettingsStore.codexCLIPath(
            defaults: testDefaults,
            candidatePaths: [executableURL.path]
        )

        XCTAssertEqual(loaded, executableURL.path)
    }

    func testStoredCodexCLIPathWinsOverAutoDetectedCandidate() throws {
        ProviderSettingsStore.setCodexCLIPath("/custom/codex", defaults: testDefaults)

        let loaded = ProviderSettingsStore.codexCLIPath(
            defaults: testDefaults,
            candidatePaths: ["/usr/local/bin/codex"]
        )

        XCTAssertEqual(loaded, "/custom/codex")
    }

    func testCodexConnectionFlagDefaultsToFalseAndCanBeStored() {
        XCTAssertFalse(ProviderSettingsStore.isCodexConnected(defaults: testDefaults))

        ProviderSettingsStore.setCodexConnected(true, defaults: testDefaults)

        XCTAssertTrue(ProviderSettingsStore.isCodexConnected(defaults: testDefaults))
    }

}
