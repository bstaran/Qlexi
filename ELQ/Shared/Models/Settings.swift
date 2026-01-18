import Foundation

struct AppSettings: Codable {
    var apiProvider: AIProvider
    var apiKey: String
    var sourceLanguage: String
    var targetLanguage: String
    var autoStart: Bool
    var modelName: String

    init(
        apiProvider: AIProvider = .claude,
        apiKey: String = "",
        sourceLanguage: String = "auto",
        targetLanguage: String = "ko",
        autoStart: Bool = false,
        modelName: String = "claude-sonnet-4-20250514"
    ) {
        self.apiProvider = apiProvider
        self.apiKey = apiKey
        self.sourceLanguage = sourceLanguage
        self.targetLanguage = targetLanguage
        self.autoStart = autoStart
        self.modelName = modelName
    }

    static let `default` = AppSettings()
}
