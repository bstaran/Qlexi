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
