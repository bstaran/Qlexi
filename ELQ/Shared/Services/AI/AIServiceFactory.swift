//
//  AIServiceFactory.swift
//  ELQ
//

import Foundation

// MARK: - AI Service Factory

enum AIServiceFactory {
    static func create(configuration: AIServiceConfiguration) -> any AIService {
        switch configuration.provider {
        case .claude:
            return ClaudeService(configuration: configuration)
        case .openai:
            return OpenAIService(configuration: configuration)
        case .gemini:
            return GeminiService(configuration: configuration)
        case .ollama:
            return OllamaService(configuration: configuration)
        case .codex:
            return CodexCLIService(configuration: configuration)
        }
    }
}
