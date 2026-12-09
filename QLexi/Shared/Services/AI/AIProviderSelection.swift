import Foundation

enum AIProviderSelection: Equatable, Sendable {
    case builtIn(AIProvider)
    case custom(UUID)
    case profile(UUID)

    private static let customPrefix = "custom:"
    private static let profilePrefix = "profile:"

    var rawValue: String {
        switch self {
        case .builtIn(let provider):
            return provider.rawValue
        case .custom(let id):
            return Self.customPrefix + id.uuidString.lowercased()
        case .profile(let id):
            return Self.profilePrefix + id.uuidString.lowercased()
        }
    }

    init?(rawValue: String) {
        if rawValue.hasPrefix(Self.profilePrefix) {
            let idString = String(rawValue.dropFirst(Self.profilePrefix.count))
            guard let id = UUID(uuidString: idString) else { return nil }
            self = .profile(id)
            return
        }
        if rawValue.hasPrefix(Self.customPrefix) {
            let idString = String(rawValue.dropFirst(Self.customPrefix.count))
            guard let id = UUID(uuidString: idString) else { return nil }
            self = .custom(id)
            return
        }
        guard let provider = AIProvider(rawValue: rawValue) else { return nil }
        self = .builtIn(provider)
    }

    static func parse(_ raw: String?) -> AIProviderSelection {
        guard let raw, let selection = AIProviderSelection(rawValue: raw) else {
            return .builtIn(.claude)
        }
        return selection
    }
}

extension AIProviderSelection {
    func displayName(defaults: UserDefaults = .standard) -> String {
        switch self {
        case .builtIn(let provider):
            return provider.displayName
        case .custom(let id):
            return CustomOpenAIProviderStore.provider(id: id, defaults: defaults)?.name
                ?? "Custom Provider"
        case .profile(let id):
            return AIProviderProfileStore.profile(id: id, defaults: defaults)?.name
                ?? "AI Provider"
        }
    }
}
