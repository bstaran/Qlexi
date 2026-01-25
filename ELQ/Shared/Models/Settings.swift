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
