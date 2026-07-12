import Foundation

struct AppSettings: Codable {
    var apiProvider: AIProvider
    var apiKey: String
    var sourceLanguage: String
    var targetLanguage: String
    var autoStart: Bool
    var modelName: String
    var customBaseURL: String?

    init(
        apiProvider: AIProvider = .claude,
        apiKey: String = "",
        sourceLanguage: String = "auto",
        targetLanguage: String = "ko",
        autoStart: Bool = false,
        modelName: String = "claude-sonnet-4-20250514",
        customBaseURL: String? = nil
    ) {
        self.apiProvider = apiProvider
        self.apiKey = apiKey
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.autoStart = autoStart
        self.modelName = modelName
        self.customBaseURL = customBaseURL
    }

    static let `default` = AppSettings()
}

// MARK: - Clipboard Translation

internal enum ClipboardTranslationSettings {
    internal static let key = "autoTranslateClipboard"
    internal static let defaultEnabled = true

    internal static func isEnabled(in userDefaults: UserDefaults = .standard) -> Bool {
        guard userDefaults.object(forKey: key) != nil else {
            return defaultEnabled
        }

        return userDefaults.bool(forKey: key)
    }
}

// MARK: - Direct Translation Quick Access

enum DirectTranslationDisplayMode: String, CaseIterable, Identifiable {
    case floatingHUD
    case mainWindow

    var id: String { rawValue }

    var title: String {
        switch self {
        case .floatingHUD:
            return "Floating HUD"
        case .mainWindow:
            return "Main Window"
        }
    }

    var description: String {
        switch self {
        case .floatingHUD:
            return "Show translations in a compact window near the cursor"
        case .mainWindow:
            return "Open ELQ and translate in the main window"
        }
    }
}

struct DirectTranslationQuickAccessSettings {
    enum Keys {
        static let displayMode = "directTranslationDisplayMode"
        static let autoDismissEnabled = "directTranslationAutoDismissEnabled"
        static let autoDismissDelay = "directTranslationAutoDismissDelay"
    }

    static let defaultDisplayMode: DirectTranslationDisplayMode = .floatingHUD
    static let defaultAutoDismissEnabled = true
    static let defaultAutoDismissDelay: TimeInterval = 10.0
    static let supportedAutoDismissDelays: [TimeInterval] = [5.0, 10.0, 30.0, 60.0]

    let displayMode: DirectTranslationDisplayMode
    let autoDismissEnabled: Bool
    let autoDismissDelay: TimeInterval

    init(userDefaults: UserDefaults = .standard) {
        if let rawMode = userDefaults.string(forKey: Keys.displayMode),
           let mode = DirectTranslationDisplayMode(rawValue: rawMode) {
            displayMode = mode
        } else {
            displayMode = Self.defaultDisplayMode
        }

        if userDefaults.object(forKey: Keys.autoDismissEnabled) == nil {
            autoDismissEnabled = Self.defaultAutoDismissEnabled
        } else {
            autoDismissEnabled = userDefaults.bool(forKey: Keys.autoDismissEnabled)
        }

        let delay = userDefaults.double(forKey: Keys.autoDismissDelay)
        if Self.supportedAutoDismissDelays.contains(delay) {
            autoDismissDelay = delay
        } else {
            autoDismissDelay = Self.defaultAutoDismissDelay
        }
    }
}
