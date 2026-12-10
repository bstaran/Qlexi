//
//  AIProviderProfile.swift
//  QLexi
//

import Foundation

// MARK: - AI Provider Profile

internal struct AIProviderProfile: Identifiable, Codable, Equatable, Sendable {
    internal let id: UUID
    internal var name: String
    internal var template: AIProviderTemplate
    internal var modelName: String
    internal var baseURL: String
    internal var reasoningEffort: String?
    internal var geminiThinkingConfig: String?
    internal var openRouterRoutingMode: OpenRouterRoutingMode?
    internal var openRouterPreferredProviders: [String]
    internal var createdAt: Date
    internal var updatedAt: Date

    internal init(
        id: UUID = UUID(),
        name: String,
        template: AIProviderTemplate,
        modelName: String,
        baseURL: String = "",
        reasoningEffort: String? = nil,
        geminiThinkingConfig: String? = nil,
        openRouterRoutingMode: OpenRouterRoutingMode? = nil,
        openRouterPreferredProviders: [String] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.template = template
        self.modelName = modelName
        self.baseURL = baseURL
        self.reasoningEffort = reasoningEffort
        self.geminiThinkingConfig = geminiThinkingConfig
        self.openRouterRoutingMode = openRouterRoutingMode
        self.openRouterPreferredProviders = openRouterPreferredProviders
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    internal nonisolated var aiProvider: AIProvider {
        template.aiProvider
    }

    internal nonisolated var openRouterOptions: OpenRouterRequestOptions {
        OpenRouterRequestOptions(
            routingMode: openRouterRoutingMode ?? .balanced,
            preferredProviders: openRouterPreferredProviders
        )
    }

    internal nonisolated var providerOptions: AIProviderOptions {
        switch template {
        case .openai, .customOpenAI:
            return .openAI(reasoningEffort: reasoningEffort)
        case .xai:
            return .xAI(reasoningEffort: reasoningEffort)
        case .openrouter:
            return .openRouter(
                options: openRouterOptions,
                reasoningEffort: reasoningEffort
            )
        case .gemini:
            return .gemini(thinkingConfig: geminiThinkingConfig)
        case .claude, .ollama:
            return .none
        }
    }

    internal nonisolated var resolvedCustomBaseURL: URL? {
        let trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return nil }

        switch template {
        case .customOpenAI:
            return CustomOpenAIProviderStore.validateBaseURL(trimmed)
        case .ollama:
            return AIProviderProfileStore.validateOllamaBaseURL(trimmed)
        default:
            return nil
        }
    }
}
