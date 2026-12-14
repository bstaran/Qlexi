//
//  KeychainManagerTests.swift
//  QLexiTests
//

@testable import QLexi
import XCTest

final class KeychainManagerTests: XCTestCase {
    // MARK: - Properties

    private let keychain = KeychainManager.shared

    /// 테스트 전용 키 접두사 (다른 데이터와 충돌 방지)
    private let testKeyPrefix = "test_keychain_\(UUID().uuidString)_"

    private var testKeys: [String] = []

    // MARK: - Setup & Teardown

    override func tearDown() async throws {
        // 테스트에서 생성한 모든 키 삭제
        for key in testKeys {
            try? keychain.delete(for: key)
        }
        testKeys.removeAll()
        try await super.tearDown()
    }

    // MARK: - Helper

    private func uniqueKey(_ suffix: String) -> String {
        let key = "\(testKeyPrefix)\(suffix)"
        testKeys.append(key)
        return key
    }

    // MARK: - Save and Load Tests

    func testSaveAndLoadRoundTrip() throws {
        let key = uniqueKey("roundtrip")
        let value = "test_api_key_12345"

        try keychain.save(value, for: key)
        let loaded = try keychain.load(for: key)

        XCTAssertEqual(loaded, value)
    }

    func testSaveAndLoadUnicodeValue() throws {
        let key = uniqueKey("unicode")
        let value = "API키-테스트-한국어-日本語"

        try keychain.save(value, for: key)
        let loaded = try keychain.load(for: key)

        XCTAssertEqual(loaded, value)
    }

    func testSaveAndLoadEmptyString() throws {
        let key = uniqueKey("empty")
        let value = ""

        try keychain.save(value, for: key)
        let loaded = try keychain.load(for: key)

        XCTAssertEqual(loaded, value)
    }

    // MARK: - Load Non-existent Key Tests

    func testLoadNonExistentKeyReturnsNil() throws {
        let key = uniqueKey("nonexistent")
        let loaded = try keychain.load(for: key)
        XCTAssertNil(loaded)
    }

    // MARK: - Overwrite Tests

    func testOverwriteExistingKey() throws {
        let key = uniqueKey("overwrite")

        try keychain.save("original_value", for: key)
        try keychain.save("updated_value", for: key)

        let loaded = try keychain.load(for: key)
        XCTAssertEqual(loaded, "updated_value")
    }

    func testSaveUpdatesExistingItemWithoutPreemptiveDelete() throws {
        let source = try sourceContents(at: "QLexi/Shared/Services/KeychainManager.swift")
        let saveMethod = try sourceSlice(
            source,
            from: "struct KeychainManager: KeychainStoring",
            to: "func load(for key: String) throws"
        )

        XCTAssertTrue(saveMethod.contains("SecItemUpdate"))
        XCTAssertFalse(saveMethod.contains("SecItemDelete"))
    }

    // MARK: - Delete Tests

    func testDeleteExistingKey() throws {
        let key = uniqueKey("delete")
        try keychain.save("to_be_deleted", for: key)

        try keychain.delete(for: key)

        let loaded = try keychain.load(for: key)
        XCTAssertNil(loaded)
    }

    func testDeleteNonExistentKeyDoesNotThrow() throws {
        let key = uniqueKey("delete_nonexistent")
        // 존재하지 않는 키 삭제는 에러를 던지지 않아야 함
        XCTAssertNoThrow(try keychain.delete(for: key))
    }

    // MARK: - Multiple Keys Tests

    func testMultipleKeysIndependent() throws {
        let key1 = uniqueKey("multi1")
        let key2 = uniqueKey("multi2")

        try keychain.save("value1", for: key1)
        try keychain.save("value2", for: key2)

        XCTAssertEqual(try keychain.load(for: key1), "value1")
        XCTAssertEqual(try keychain.load(for: key2), "value2")

        // key1 삭제 후 key2는 영향 없음
        try keychain.delete(for: key1)
        XCTAssertNil(try keychain.load(for: key1))
        XCTAssertEqual(try keychain.load(for: key2), "value2")
    }

    // MARK: - Data Protection Keychain & Test Isolation Tests

    func testSharedManagerUsesInMemoryStoreUnderTests() {
        XCTAssertTrue(KeychainManager.isRunningUnderTests)
    }

    func testBaseQueryIncludesDataProtectionFlagWhenEnabled() {
        let dpQuery = keychain.baseQuery(for: "sample_key", useDataProtection: true)
        XCTAssertEqual(dpQuery[kSecUseDataProtectionKeychain as String] as? Bool, true)

        let legacyQuery = keychain.baseQuery(for: "sample_key", useDataProtection: false)
        XCTAssertNil(legacyQuery[kSecUseDataProtectionKeychain as String])
    }

    func testSaveUsesDataProtectionFirstAndFallsBackOnMissingEntitlement() throws {
        var addQueries: [[String: Any]] = []
        let manager = KeychainManager(
            systemOperations: KeychainSystemOperations(
                update: { query, _ in
                    let dict = query as? [String: Any] ?? [:]
                    let isDP = dict[kSecUseDataProtectionKeychain as String] as? Bool == true
                    return isDP ? errSecMissingEntitlement : errSecItemNotFound
                },
                add: { query in
                    let dict = query as? [String: Any] ?? [:]
                    addQueries.append(dict)
                    return errSecSuccess
                },
                copyMatching: { _ in (errSecItemNotFound, nil) },
                delete: { _ in errSecSuccess }
            )
        )

        try manager.save("secret_value", for: "apiKey.claude")

        XCTAssertEqual(addQueries.count, 1)
        XCTAssertNil(addQueries[0][kSecUseDataProtectionKeychain as String])
    }

    func testLoadMigratesLegacyItemToDataProtectionKeychain() throws {
        var savedDPQueries: [[String: Any]] = []
        var deletedQueries: [[String: Any]] = []
        let legacyData = Data("legacy_secret".utf8)

        let manager = KeychainManager(
            systemOperations: KeychainSystemOperations(
                update: { _, _ in errSecItemNotFound },
                add: { query in
                    let dict = query as? [String: Any] ?? [:]
                    savedDPQueries.append(dict)
                    return errSecSuccess
                },
                copyMatching: { query in
                    let dict = query as? [String: Any] ?? [:]
                    let isDP = dict[kSecUseDataProtectionKeychain as String] as? Bool == true
                    if isDP {
                        return (errSecItemNotFound, nil)
                    }
                    return (errSecSuccess, legacyData as CFData)
                },
                delete: { query in
                    let dict = query as? [String: Any] ?? [:]
                    deletedQueries.append(dict)
                    return errSecSuccess
                }
            )
        )

        let loaded = try manager.load(for: "apiKey.openai")

        XCTAssertEqual(loaded, "legacy_secret")
        XCTAssertEqual(savedDPQueries.count, 1)
        XCTAssertEqual(savedDPQueries[0][kSecUseDataProtectionKeychain as String] as? Bool, true)
        XCTAssertEqual(deletedQueries.count, 1)
        XCTAssertNil(deletedQueries[0][kSecUseDataProtectionKeychain as String])
    }

    func testDeleteCleansBothStoresAndIgnoresMissingEntitlement() throws {
        var deletedFlags: [Bool] = []
        let manager = KeychainManager(
            systemOperations: KeychainSystemOperations(
                update: { _, _ in errSecItemNotFound },
                add: { _ in errSecSuccess },
                copyMatching: { _ in (errSecItemNotFound, nil) },
                delete: { query in
                    let dict = query as? [String: Any] ?? [:]
                    let isDP = dict[kSecUseDataProtectionKeychain as String] as? Bool == true
                    deletedFlags.append(isDP)
                    return isDP ? errSecMissingEntitlement : errSecSuccess
                }
            )
        )

        try manager.delete(for: "apiKey.gemini")

        XCTAssertEqual(deletedFlags, [true, false])
    }

    func testEntitlementsDeclareKeychainAccessGroup() throws {
        let entitlementsURL = projectRootURL.appending(path: "QLexi/QLexi.entitlements")
        let data = try Data(contentsOf: entitlementsURL)
        let plist = try XCTUnwrap(
            PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        )
        let groups = try XCTUnwrap(plist["keychain-access-groups"] as? [String])
        XCTAssertTrue(groups.contains("$(AppIdentifierPrefix)com.AB.QLexi"))
    }

    // MARK: - Source Helpers

    private var projectRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func sourceContents(at path: String) throws -> String {
        let url = projectRootURL.appending(path: path)
        return try String(contentsOf: url, encoding: .utf8)
    }

    private func sourceSlice(_ source: String, from start: String, to end: String) throws -> Substring {
        let startIndex = try XCTUnwrap(source.range(of: start)?.lowerBound)
        let endIndex = try XCTUnwrap(source.range(of: end, range: startIndex..<source.endIndex)?.lowerBound)
        return source[startIndex..<endIndex]
    }
}
