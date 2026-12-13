import Foundation
import OSLog

enum CustomOpenAIProviderStoreError: LocalizedError {
    case emptyName
    case duplicateName
    case emptyModel
    case invalidBaseURL
    case notFound

    var errorDescription: String? {
        switch self {
        case .emptyName:
            return "이름을 입력해 주세요."
        case .duplicateName:
            return "같은 이름의 커스텀 Provider가 이미 있습니다."
        case .emptyModel:
            return "모델 이름을 입력해 주세요."
        case .invalidBaseURL:
            return "유효하지 않은 Base URL입니다."
        case .notFound:
            return "커스텀 Provider를 찾을 수 없습니다."
        }
    }
}

enum CustomOpenAIProviderStore {
    private static let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "QLexi",
        category: "CustomOpenAIProviderStore"
    )

    private static let providersKey = "customOpenAIProviders.v1"

    // MARK: - Registry

    static func all(defaults: UserDefaults = .standard) -> [CustomOpenAIProvider] {
        guard let data = defaults.data(forKey: providersKey) else { return [] }
        return (try? JSONDecoder().decode([CustomOpenAIProvider].self, from: data)) ?? []
    }

    static func provider(id: UUID, defaults: UserDefaults = .standard) -> CustomOpenAIProvider? {
        all(defaults: defaults).first { $0.id == id }
    }

    static func upsert(
        _ provider: CustomOpenAIProvider,
        defaults: UserDefaults = .standard
    ) throws {
        var normalized = provider
        normalized.name = provider.name.trimmingCharacters(in: .whitespacesAndNewlines)
        normalized.modelName = provider.modelName.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !normalized.name.isEmpty else {
            throw CustomOpenAIProviderStoreError.emptyName
        }
        guard !normalized.modelName.isEmpty else {
            throw CustomOpenAIProviderStoreError.emptyModel
        }
        guard let validatedBaseURL = validateBaseURL(provider.baseURL) else {
            throw CustomOpenAIProviderStoreError.invalidBaseURL
        }
        normalized.baseURL = validatedBaseURL.absoluteString

        var providers = all(defaults: defaults)
        let hasDuplicateName = providers.contains { existing in
            existing.id != normalized.id
                && existing.name.caseInsensitiveCompare(normalized.name) == .orderedSame
        }
        guard !hasDuplicateName else {
            throw CustomOpenAIProviderStoreError.duplicateName
        }

        if let index = providers.firstIndex(where: { $0.id == normalized.id }) {
            providers[index] = normalized
        } else {
            providers.append(normalized)
        }

        let data = try JSONEncoder().encode(providers)
        defaults.set(data, forKey: providersKey)
    }

    static func delete(
        id: UUID,
        defaults: UserDefaults = .standard,
        keychain: any KeychainStoring = KeychainManager.shared
    ) {
        var providers = all(defaults: defaults)
        providers.removeAll { $0.id == id }

        if let data = try? JSONEncoder().encode(providers) {
            defaults.set(data, forKey: providersKey)
        } else {
            defaults.removeObject(forKey: providersKey)
        }

        _ = setApiKey("", for: id, keychain: keychain)
        defaults.removeObject(forKey: connectedKey(for: id))
    }

    // MARK: - API Key

    static func apiKey(
        for id: UUID,
        keychain: any KeychainStoring = KeychainManager.shared
    ) -> String {
        (try? keychain.load(for: apiKeyKey(for: id))) ?? ""
    }

    @discardableResult
    static func setApiKey(
        _ value: String,
        for id: UUID,
        keychain: any KeychainStoring = KeychainManager.shared
    ) -> Result<Void, Error> {
        let key = apiKeyKey(for: id)

        do {
            if value.isEmpty {
                try keychain.delete(for: key)
            } else {
                try keychain.save(value, for: key)
            }
            return .success(())
        } catch {
            logger.error("Keychain save failed: \(error.localizedDescription, privacy: .public)")
            return .failure(error)
        }
    }

    // MARK: - Connection Status

    static func isConnected(id: UUID, defaults: UserDefaults = .standard) -> Bool {
        defaults.bool(forKey: connectedKey(for: id))
    }

    static func setConnected(_ value: Bool, id: UUID, defaults: UserDefaults = .standard) {
        defaults.set(value, forKey: connectedKey(for: id))
    }

    // MARK: - Validation

    /// Validates and normalizes an OpenAI-compatible API root.
    /// Strips trailing slashes and accidental endpoint suffixes like `/chat/completions`
    /// so callers can safely append `models` / `chat/completions`.
    nonisolated static func validateBaseURL(_ string: String) -> URL? {
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host,
              host.isEmpty == false else {
            return nil
        }

        var path = url.path
        let endpointSuffixes = ["/chat/completions", "/completions"]
        for suffix in endpointSuffixes where path.lowercased().hasSuffix(suffix) {
            path.removeLast(suffix.count)
            break
        }
        while path.hasSuffix("/") {
            path.removeLast()
        }

        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        components.port = url.port
        components.path = path
        return components.url
    }

    // MARK: - Private Methods

    private static func apiKeyKey(for id: UUID) -> String {
        "apiKey.custom.\(id.uuidString)"
    }

    private static func connectedKey(for id: UUID) -> String {
        "providerConnected.custom.\(id.uuidString)"
    }
}
