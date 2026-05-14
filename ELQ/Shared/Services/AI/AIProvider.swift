//
//  AIProvider.swift
//  ELQ
//

import Foundation

// MARK: - AI Provider

enum AIProvider: String, CaseIterable, Codable, Identifiable, Sendable {
    case claude
    case openai
    case gemini
    case ollama
    case codex

    nonisolated static let settingsSelectableProviders: [AIProvider] = [.claude, .openai, .gemini, .ollama]

    nonisolated var id: String { rawValue }

    nonisolated var displayName: String {
        switch self {
        case .claude: return "Claude"
        case .openai: return "OpenAI"
        case .gemini: return "Gemini"
        case .ollama: return "Ollama"
        case .codex: return "Codex"
        }
    }

    nonisolated var baseURL: URL {
        switch self {
        case .claude:
            return URL(string: "https://api.anthropic.com/v1")!
        case .openai:
            return URL(string: "https://api.openai.com/v1")!
        case .gemini:
            return URL(string: "https://generativelanguage.googleapis.com/v1beta")!
        case .ollama:
            return URL(string: "http://localhost:11434")!
        case .codex:
            return URL(string: "https://codex.local")!
        }
    }
}
