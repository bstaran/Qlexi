//
//  AIProviderConnectionChecker.swift
//  ELQ
//

import Foundation

// MARK: - AI Provider Connection

struct AIProviderConnectionResult: Equatable, Sendable {
    let provider: AIProvider
    let modelCount: Int
    let message: String
}

enum AIProviderConnectionError: LocalizedError, Sendable {
    case missingAPIKey(provider: AIProvider)
    case noModels(provider: AIProvider)
    case unsupportedProvider(provider: AIProvider)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey(let provider):
            return "\(provider.displayName) API 키를 입력한 뒤 저장해 주세요."
        case .noModels(let provider):
            return "\(provider.displayName) 연결은 되었지만 사용 가능한 모델을 찾지 못했습니다."
        case .unsupportedProvider(let provider):
            return "\(provider.displayName)은 이 방식으로 연결을 확인할 수 없습니다."
        }
    }
}

nonisolated protocol AIProviderModelFetching: Sendable {
    func fetchModels(provider: AIProvider, apiKey: String, customBaseURL: URL?) async throws -> [String]
}

nonisolated struct ModelListProviderModelFetcher: AIProviderModelFetching {
    func fetchModels(provider: AIProvider, apiKey: String, customBaseURL: URL?) async throws -> [String] {
        try await ModelListService.fetchModels(
            provider: provider,
            apiKey: apiKey,
            customBaseURL: customBaseURL
        )
    }
}

actor AIProviderConnectionChecker {
    private static let supportedProviders = Set(AIProvider.settingsSelectableProviders)
    private static let providersRequiringAPIKey: Set<AIProvider> = [.claude, .openai, .gemini]

    private let modelFetcher: any AIProviderModelFetching

    init(modelFetcher: any AIProviderModelFetching = ModelListProviderModelFetcher()) {
        self.modelFetcher = modelFetcher
    }

    func connect(provider: AIProvider, apiKey: String, customBaseURL: URL?) async throws -> AIProviderConnectionResult {
        guard Self.supportedProviders.contains(provider) else {
            throw AIProviderConnectionError.unsupportedProvider(provider: provider)
        }

        let trimmedAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if Self.providersRequiringAPIKey.contains(provider) && trimmedAPIKey.isEmpty {
            throw AIProviderConnectionError.missingAPIKey(provider: provider)
        }

        let models = try await modelFetcher.fetchModels(
            provider: provider,
            apiKey: trimmedAPIKey,
            customBaseURL: customBaseURL
        )

        guard models.isEmpty == false else {
            throw AIProviderConnectionError.noModels(provider: provider)
        }

        return AIProviderConnectionResult(
            provider: provider,
            modelCount: models.count,
            message: "\(provider.displayName) 연결이 완료되었습니다. 사용 가능한 모델 \(models.count)개를 확인했습니다."
        )
    }
}
