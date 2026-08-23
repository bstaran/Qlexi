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
    let reasoningEffort: String?
    /// Gemini 전용. `off` / `auto` / `minimal|low|medium|high` / 정수(토큰 수) 형식의 원본 입력값.
    let geminiThinkingConfig: String?

    init(
        apiKey: String,
        provider: AIProvider,
        model: String? = nil,
        maxTokens: Int = 4096,
        temperature: Double = 0.7,
        customBaseURL: URL? = nil,
        openRouterOptions: OpenRouterRequestOptions? = nil,
        reasoningEffort: String? = nil,
        geminiThinkingConfig: String? = nil
    ) {
        self.apiKey = apiKey
        self.provider = provider
        self.model = model
        self.maxTokens = maxTokens
        self.temperature = temperature
        self.customBaseURL = customBaseURL
        self.openRouterOptions = openRouterOptions
        self.reasoningEffort = reasoningEffort.map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        self.geminiThinkingConfig = geminiThinkingConfig.map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    /// 공백이 아닌 effort 값. 요청 바디의 `reasoning.effort`로 전송됩니다.
    nonisolated var effectiveReasoningEffort: String? {
        guard let reasoningEffort, reasoningEffort.isEmpty == false else { return nil }
        return reasoningEffort
    }

    /// Gemini `generationConfig.thinkingConfig` 페이로드.
    /// 지원 입력: `off`(사고 끔), `auto`/`dynamic`(모델 판단), 레벨(`minimal|low|medium|high`),
    /// 정수(thinkingBudget 토큰 수). 유효하지 않은 입력은 무시하고 nil을 반환합니다.
    nonisolated var geminiThinkingConfigPayload: [String: Any]? {
        guard let geminiThinkingConfig, geminiThinkingConfig.isEmpty == false else { return nil }

        switch geminiThinkingConfig.lowercased() {
        case "off":
            return ["thinkingBudget": 0]
        case "auto", "dynamic":
            return ["thinkingBudget": -1]
        case "minimal", "low", "medium", "high":
            return ["thinkingLevel": geminiThinkingConfig.lowercased()]
        default:
            guard let budget = Int(geminiThinkingConfig) else { return nil }
            return ["thinkingBudget": budget]
        }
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
