import Foundation

enum AIProviderSelection: Equatable, Sendable {
    case builtIn(AIProvider)
    case custom(UUID)

    private static let customPrefix = "custom:"

    var rawValue: String {
        switch self {
        case .builtIn(let provider):
            return provider.rawValue
        case .custom(let id):
            return Self.customPrefix + id.uuidString.lowercased()
        }
    }

    init?(rawValue: String) {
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
        }
    }
}
