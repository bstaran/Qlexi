//
//  AIProviderTemplate.swift
//  QLexi
//

import Foundation

// MARK: - AI Provider Template

internal enum AIProviderTemplate: String, CaseIterable, Codable, Identifiable, Sendable {
    case claude
    case openai
    case xai
    case openrouter
    case gemini
    case ollama
    case customOpenAI

    internal nonisolated var id: String { rawValue }

    internal nonisolated var aiProvider: AIProvider {
        switch self {
        case .claude:
            return .claude
        case .openai, .customOpenAI:
            return .openai
        case .xai:
            return .xai
        case .openrouter:
            return .openrouter
        case .gemini:
            return .gemini
        case .ollama:
            return .ollama
        }
    }

    internal nonisolated var systemImage: String {
        switch self {
        case .claude:
            return "brain.head.profile"
        case .openai:
            return "cpu"
        case .xai:
            return "bolt"
        case .openrouter:
            return "arrow.triangle.branch"
        case .gemini:
            return "sparkles"
        case .ollama:
            return "server.rack"
        case .customOpenAI:
            return "slider.horizontal.3"
        }
    }

    internal nonisolated var displayName: String {
        displayName(in: L10n.resolvedLanguage())
    }

    internal nonisolated func displayName(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .claude:
            return "Claude"
        case .openai:
            return "OpenAI"
        case .xai:
            return "xAI (Grok)"
        case .openrouter:
            return "OpenRouter"
        case .gemini:
            return "Gemini"
        case .ollama:
            return "Ollama"
        case .customOpenAI:
            return language.text(ko: "커스텀 (OpenAI 호환)", en: "Custom (OpenAI-Compatible)")
        }
    }

    internal nonisolated func description(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .claude:
            return language.text(
                ko: "Anthropic Claude API를 사용합니다",
                en: "Connects to the Anthropic Claude API"
            )
        case .openai:
            return language.text(
                ko: "OpenAI 공식 API를 사용합니다",
                en: "Connects to the official OpenAI API"
            )
        case .xai:
            return language.text(
                ko: "xAI Grok API를 사용합니다",
                en: "Connects to the xAI Grok API"
            )
        case .openrouter:
            return language.text(
                ko: "OpenRouter를 통해 다양한 모델과 프로바이더를 라우팅합니다",
                en: "Routes across models and upstream providers via OpenRouter"
            )
        case .gemini:
            return language.text(
                ko: "Google Gemini API를 사용합니다",
                en: "Connects to the Google Gemini API"
            )
        case .ollama:
            return language.text(
                ko: "로컬 또는 원격 Ollama 서버에 연결합니다",
                en: "Connects to a local or remote Ollama server"
            )
        case .customOpenAI:
            return language.text(
                ko: "OpenAI 호환 API 엔드포인트에 연결합니다",
                en: "Connects to any OpenAI-compatible API endpoint"
            )
        }
    }

    internal nonisolated var requiresAPIKey: Bool {
        switch self {
        case .ollama, .customOpenAI:
            return false
        case .claude, .openai, .xai, .openrouter, .gemini:
            return true
        }
    }

    internal nonisolated var requiresBaseURL: Bool {
        self == .customOpenAI
    }

    internal nonisolated var supportsCustomBaseURL: Bool {
        self == .ollama || self == .customOpenAI
    }

    internal nonisolated var supportsReasoningEffort: Bool {
        switch self {
        case .openai, .xai, .openrouter, .customOpenAI:
            return true
        case .claude, .gemini, .ollama:
            return false
        }
    }

    internal nonisolated var reasoningEffortParameterName: String {
        self == .xai ? "reasoning_effort" : "reasoning.effort"
    }

    internal nonisolated var supportsOpenRouterOptions: Bool {
        self == .openrouter
    }

    internal nonisolated var supportsGeminiThinking: Bool {
        self == .gemini
    }

    internal nonisolated func apiKeyPlaceholder(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .claude:
            return "sk-ant-..."
        case .openai:
            return "sk-..."
        case .xai:
            return "xai-..."
        case .openrouter:
            return "sk-or-..."
        case .gemini:
            return "AIza..."
        case .ollama, .customOpenAI:
            return language.text(ko: "API 키 입력", en: "Enter API key")
        }
    }

    internal nonisolated func modelFieldTitle(in language: ResolvedAppLanguage) -> String {
        if self == .openrouter {
            return language.text(ko: "모델 ID", en: "Model ID")
        }
        return language.text(ko: "모델 이름", en: "Model Name")
    }

    internal nonisolated func modelFieldDescription(in language: ResolvedAppLanguage) -> String {
        if self == .openrouter {
            return language.text(
                ko: "author/model 형식의 OpenRouter 모델 식별자입니다",
                en: "OpenRouter slug in author/model form"
            )
        }
        return language.text(
            ko: "번역 요청에 사용할 모델 식별자입니다",
            en: "Model identifier used for translation requests"
        )
    }

    internal nonisolated func modelPlaceholder(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .openrouter:
            return "author/model"
        default:
            return language.text(ko: "모델 이름 입력", en: "Enter model name")
        }
    }

    internal nonisolated func namePlaceholder(in language: ResolvedAppLanguage) -> String {
        switch self {
        case .claude:
            return "Claude Sonnet"
        case .openai:
            return "OpenAI GPT"
        case .xai:
            return "Grok Fast"
        case .openrouter:
            return "OpenRouter"
        case .gemini:
            return "Gemini Flash"
        case .ollama:
            return "Local Ollama"
        case .customOpenAI:
            return language.text(ko: "내 프로바이더", en: "My Provider")
        }
    }

    internal nonisolated init(builtInProvider: AIProvider) {
        switch builtInProvider {
        case .claude:
            self = .claude
        case .openai:
            self = .openai
        case .xai:
            self = .xai
        case .openrouter:
            self = .openrouter
        case .gemini:
            self = .gemini
        case .ollama:
            self = .ollama
        }
    }
}
