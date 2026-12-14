//
//  KeychainManager.swift
//  QLexi
//
//  Secure storage for API keys using macOS Data Protection Keychain.
//

import Foundation
import OSLog
import Security

// MARK: - Keychain Error

enum KeychainError: LocalizedError {
    case saveFailed(OSStatus)
    case loadFailed(OSStatus)
    case deleteFailed(OSStatus)
    case encodingError

    var errorDescription: String? {
        switch self {
        case .saveFailed(let status):
            return "Keychain 저장 실패 (OSStatus: \(status))"
        case .loadFailed(let status):
            return "Keychain 로드 실패 (OSStatus: \(status))"
        case .deleteFailed(let status):
            return "Keychain 삭제 실패 (OSStatus: \(status))"
        case .encodingError:
            return "문자열 인코딩 오류"
        }
    }
}

// MARK: - Keychain Storing Protocol

internal protocol KeychainStoring {
    func save(_ value: String, for key: String) throws
    func load(for key: String) throws -> String?
    func delete(for key: String) throws
}

// MARK: - In-Memory Keychain Store (Test Isolation)

internal final class InMemoryKeychainStore: KeychainStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String: String] = [:]

    internal init() {}

    internal func save(_ value: String, for key: String) throws {
        lock.withLock {
            storage[key] = value
        }
    }

    internal func load(for key: String) throws -> String? {
        lock.withLock {
            storage[key]
        }
    }

    internal func delete(for key: String) throws {
        lock.withLock {
            _ = storage.removeValue(forKey: key)
        }
    }
}

// MARK: - System Keychain Operations

internal struct KeychainSystemOperations: Sendable {
    internal let update: @Sendable (CFDictionary, CFDictionary) -> OSStatus
    internal let add: @Sendable (CFDictionary) -> OSStatus
    internal let copyMatching: @Sendable (CFDictionary) -> (OSStatus, AnyObject?)
    internal let delete: @Sendable (CFDictionary) -> OSStatus

    internal init(
        update: @escaping @Sendable (CFDictionary, CFDictionary) -> OSStatus,
        add: @escaping @Sendable (CFDictionary) -> OSStatus,
        copyMatching: @escaping @Sendable (CFDictionary) -> (OSStatus, AnyObject?),
        delete: @escaping @Sendable (CFDictionary) -> OSStatus
    ) {
        self.update = update
        self.add = add
        self.copyMatching = copyMatching
        self.delete = delete
    }
}

// MARK: - Keychain Manager

struct KeychainManager: KeychainStoring {
    // MARK: - Properties

    static let shared = KeychainManager()

    private static let logger = Logger(subsystem: "com.AB.QLexi", category: "KeychainManager")

    internal static var isRunningUnderTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    private let serviceName = "com.qlexi.app"
    private let inMemoryStore: InMemoryKeychainStore?
    private let systemOperations: KeychainSystemOperations?

    // MARK: - Initialization

    private init() {
        self.inMemoryStore = Self.isRunningUnderTests ? InMemoryKeychainStore() : nil
        self.systemOperations = nil
    }

    internal init(inMemoryStore: InMemoryKeychainStore) {
        self.inMemoryStore = inMemoryStore
        self.systemOperations = nil
    }

    internal init(systemOperations: KeychainSystemOperations) {
        self.inMemoryStore = nil
        self.systemOperations = systemOperations
    }

    // MARK: - Public Methods

    func save(_ value: String, for key: String) throws {
        if let inMemoryStore {
            try inMemoryStore.save(value, for: key)
            return
        }

        guard let data = value.data(using: .utf8) else {
            throw KeychainError.encodingError
        }

        let status = saveData(data, for: key, useDataProtection: true)
        if status == errSecSuccess {
            return
        }

        if status == errSecMissingEntitlement {
            Self.logger.notice("Data Protection Keychain entitlement missing; falling back to legacy keychain.")
            let fallbackStatus = saveData(data, for: key, useDataProtection: false)
            guard fallbackStatus == errSecSuccess else {
                throw KeychainError.saveFailed(fallbackStatus)
            }
            return
        }

        throw KeychainError.saveFailed(status)
    }

    private func saveData(_ data: Data, for key: String, useDataProtection: Bool) -> OSStatus {
        let itemQuery = baseQuery(for: key, useDataProtection: useDataProtection)
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let updateStatus = performUpdate(itemQuery as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecSuccess {
            return errSecSuccess
        }
        guard updateStatus == errSecItemNotFound else {
            return updateStatus
        }

        var addQuery = itemQuery
        addQuery.merge(attributes) { _, newValue in newValue }
        return performAdd(addQuery as CFDictionary)
    }

    private func performUpdate(_ query: CFDictionary, _ attributes: CFDictionary) -> OSStatus {
        if let systemOperations {
            return systemOperations.update(query, attributes)
        }
        return SecItemUpdate(query, attributes)
    }

    private func performAdd(_ query: CFDictionary) -> OSStatus {
        if let systemOperations {
            return systemOperations.add(query)
        }
        return SecItemAdd(query, nil)
    }

    func load(for key: String) throws -> String? {
        if let inMemoryStore {
            return try inMemoryStore.load(for: key)
        }

        let (dpStatus, dpResult) = loadRaw(for: key, useDataProtection: true)
        if dpStatus == errSecSuccess {
            return decodeString(from: dpResult)
        }

        if dpStatus == errSecMissingEntitlement {
            Self.logger.notice("Data Protection Keychain entitlement missing on load; using legacy keychain.")
            return try loadFromLegacyKeychain(for: key)
        }

        if dpStatus == errSecItemNotFound {
            guard let legacyValue = try loadFromLegacyKeychain(for: key) else {
                return nil
            }
            migrateLegacyValueToDataProtection(legacyValue, for: key)
            return legacyValue
        }

        throw KeychainError.loadFailed(dpStatus)
    }

    func delete(for key: String) throws {
        if let inMemoryStore {
            try inMemoryStore.delete(for: key)
            return
        }

        let dpStatus = performDelete(baseQuery(for: key, useDataProtection: true) as CFDictionary)
        let dpIgnored = dpStatus == errSecSuccess
            || dpStatus == errSecItemNotFound
            || dpStatus == errSecMissingEntitlement
        guard dpIgnored else {
            throw KeychainError.deleteFailed(dpStatus)
        }

        let legacyStatus = performDelete(baseQuery(for: key, useDataProtection: false) as CFDictionary)
        guard legacyStatus == errSecSuccess || legacyStatus == errSecItemNotFound else {
            throw KeychainError.deleteFailed(legacyStatus)
        }
    }

    // MARK: - Private Helpers

    internal func baseQuery(for key: String, useDataProtection: Bool) -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key
        ]
        if useDataProtection {
            query[kSecUseDataProtectionKeychain as String] = true
        }
        return query
    }

    private func loadRaw(for key: String, useDataProtection: Bool) -> (OSStatus, AnyObject?) {
        var query = baseQuery(for: key, useDataProtection: useDataProtection)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        return performCopyMatching(query as CFDictionary)
    }

    private func loadFromLegacyKeychain(for key: String) throws -> String? {
        let (status, result) = loadRaw(for: key, useDataProtection: false)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess else {
            throw KeychainError.loadFailed(status)
        }
        return decodeString(from: result)
    }

    private func migrateLegacyValueToDataProtection(_ value: String, for key: String) {
        guard let data = value.data(using: .utf8) else {
            return
        }
        let status = saveData(data, for: key, useDataProtection: true)
        if status == errSecSuccess {
            _ = performDelete(baseQuery(for: key, useDataProtection: false) as CFDictionary)
        }
    }

    private func decodeString(from result: AnyObject?) -> String? {
        guard let data = result as? Data,
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }
        return string
    }

    private func performCopyMatching(_ query: CFDictionary) -> (OSStatus, AnyObject?) {
        if let systemOperations {
            return systemOperations.copyMatching(query)
        }
        var result: AnyObject?
        let status = SecItemCopyMatching(query, &result)
        return (status, result)
    }

    private func performDelete(_ query: CFDictionary) -> OSStatus {
        if let systemOperations {
            return systemOperations.delete(query)
        }
        return SecItemDelete(query)
    }
}
