//
//  AIServiceConfiguration.swift
//  ELQ
//

import Foundation

// MARK: - AI Service Configuration

struct AIServiceConfiguration: Sendable {
    let apiKey: String
    let provider: AIProvider
    let model: String?
    let maxTokens: Int
    let temperature: Double
    let customBaseURL: URL?
    let openRouterOptions: OpenRouterRequestOptions?

    init(
        apiKey: String,
        provider: AIProvider,
        model: String? = nil,
        maxTokens: Int = 4096,
        temperature: Double = 0.7,
        customBaseURL: URL? = nil,
        openRouterOptions: OpenRouterRequestOptions? = nil
    ) {
        self.apiKey = apiKey
        self.provider = provider
        self.model = model
        self.maxTokens = maxTokens
        self.temperature = temperature
        self.customBaseURL = customBaseURL
        self.openRouterOptions = openRouterOptions
    }

    nonisolated var defaultModel: String {
        if let model = model {
            return model
        }
        switch provider {
        case .claude:
            return "claude-sonnet-4-20250514"
        case .openai:
            return "gpt-4o"
        case .openrouter:
            return "openai/gpt-4o"
        case .gemini:
            return "gemini-2.5-flash-lite"
        case .ollama:
            return "llama2"
        }
    }

    nonisolated var effectiveBaseURL: URL {
        return customBaseURL ?? provider.baseURL
    }
}
