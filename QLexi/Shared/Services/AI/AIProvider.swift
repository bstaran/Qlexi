//
//  AIProvider.swift
//  QLexi
//

import Foundation

// MARK: - AI Provider

enum AIProvider: String, CaseIterable, Codable, Identifiable, Sendable {
    case claude
    case openai
    case xai
    case openrouter
    case gemini
    case ollama

    nonisolated static let settingsSelectableProviders: [AIProvider] = [
        .claude, .openai, .xai, .openrouter, .gemini, .ollama
    ]

    nonisolated var id: String { rawValue }

    nonisolated var displayName: String {
        switch self {
        case .claude: return "Claude"
        case .openai: return "OpenAI"
        case .xai: return "xAI (Grok)"
        case .openrouter: return "OpenRouter"
        case .gemini: return "Gemini"
        case .ollama: return "Ollama"
        }
    }

    nonisolated var baseURL: URL {
        switch self {
        case .claude:
            return URL(string: "https://api.anthropic.com/v1")!
        case .openai:
            return URL(string: "https://api.openai.com/v1")!
        case .xai:
            return URL(string: "https://api.x.ai/v1")!
        case .openrouter:
            return URL(string: "https://openrouter.ai/api/v1")!
        case .gemini:
            return URL(string: "https://generativelanguage.googleapis.com/v1beta")!
        case .ollama:
            return URL(string: "http://localhost:11434")!
        }
    }

    /// OpenAI Chat Completions 호환 API를 사용하는 프로바이더
    nonisolated var usesOpenAICompatibleChatCompletions: Bool {
        switch self {
        case .openai, .xai, .openrouter:
            return true
        case .claude, .gemini, .ollama:
            return false
        }
    }

    /// 요청 바디에 `reasoning.effort`를 지원하는 프로바이더
    nonisolated var supportsReasoningEffort: Bool {
        usesOpenAICompatibleChatCompletions
    }
}
