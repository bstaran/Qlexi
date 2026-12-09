//
//  ProviderSettingsSnapshot.swift
//  QLexi
//

import Foundation

// MARK: - Provider Settings Snapshot

struct ProviderSettingsSnapshot: Equatable, Sendable {
    let provider: AIProvider
    let purpose: AIUsagePurpose
    var apiKey: String
    var modelName: String
    var customBaseURL: String
    var options: AIProviderOptions

    init(
        provider: AIProvider,
        purpose: AIUsagePurpose = .generalTranslation,
        apiKey: String = "",
        modelName: String = "",
        customBaseURL: String = "",
        options: AIProviderOptions = .none
    ) {
        self.provider = provider
        self.purpose = purpose
        self.apiKey = apiKey
        self.modelName = modelName
        self.customBaseURL = customBaseURL
        self.options = options
    }

    var reasoningEffort: String {
        switch options {
        case .openAI(let effort), .xAI(let effort), .openRouter(_, let effort):
            return effort ?? ""
        case .none, .gemini:
            return ""
        }
    }

    var geminiThinkingConfig: String {
        guard case .gemini(let config) = options else { return "" }
        return config ?? ""
    }

    var openRouterOptions: OpenRouterRequestOptions {
        guard case .openRouter(let options, _) = options else {
            return OpenRouterRequestOptions()
        }
        return options
    }
}
