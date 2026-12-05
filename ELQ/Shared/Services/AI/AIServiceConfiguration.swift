//
//  AIServiceConfiguration.swift
//  ELQ
//

import Foundation

// MARK: - AI Request Kind

enum AIRequestKind: Sendable, Equatable {
    case chat
    case translation
}

// MARK: - AI Provider Options

/// 프로바이더별 전용 요청 옵션.
/// 유효하지 않은 프로바이더와 옵션 조합을 타입 수준에서 분리합니다.
enum AIProviderOptions: Equatable, Sendable {
    case none
    case openAI(reasoningEffort: String? = nil)
    case xAI(reasoningEffort: String? = nil)
    case openRouter(
        options: OpenRouterRequestOptions = OpenRouterRequestOptions(),
        reasoningEffort: String? = nil
    )
    case gemini(thinkingConfig: String? = nil)
}

// MARK: - AI Service Configuration

struct AIServiceConfiguration: Sendable {
    let apiKey: String
    let provider: AIProvider
    let model: String?
    let maxTokens: Int
    let temperature: Double
    let translationTemperature: Double
    let customBaseURL: URL?
    let providerOptions: AIProviderOptions

    init(
        apiKey: String,
        provider: AIProvider,
        model: String? = nil,
        maxTokens: Int = 4096,
        temperature: Double = 0.7,
        translationTemperature: Double = 0.2,
        customBaseURL: URL? = nil,
        providerOptions: AIProviderOptions
    ) {
        self.apiKey = apiKey
        self.provider = provider
        self.model = model
        self.maxTokens = maxTokens
        self.temperature = temperature
        self.translationTemperature = translationTemperature
        self.customBaseURL = customBaseURL
        self.providerOptions = Self.normalizedProviderOptions(providerOptions)
    }

    init(
        apiKey: String,
        provider: AIProvider,
        model: String? = nil,
        maxTokens: Int = 4096,
        temperature: Double = 0.7,
        translationTemperature: Double = 0.2,
        customBaseURL: URL? = nil,
        openRouterOptions: OpenRouterRequestOptions? = nil,
        reasoningEffort: String? = nil,
        geminiThinkingConfig: String? = nil
    ) {
        let resolvedOptions: AIProviderOptions
        switch provider {
        case .openai:
            resolvedOptions = .openAI(reasoningEffort: reasoningEffort)
        case .xai:
            resolvedOptions = .xAI(reasoningEffort: reasoningEffort)
        case .openrouter:
            resolvedOptions = .openRouter(
                options: openRouterOptions ?? OpenRouterRequestOptions(),
                reasoningEffort: reasoningEffort
            )
        case .gemini:
            resolvedOptions = .gemini(thinkingConfig: geminiThinkingConfig)
        case .claude, .ollama:
            resolvedOptions = .none
        }

        self.init(
            apiKey: apiKey,
            provider: provider,
            model: model,
            maxTokens: maxTokens,
            temperature: temperature,
            translationTemperature: translationTemperature,
            customBaseURL: customBaseURL,
            providerOptions: resolvedOptions
        )
    }

    /// OpenRouter 전용 라우팅 옵션. OpenRouter가 아니면 nil.
    nonisolated var openRouterOptions: OpenRouterRequestOptions? {
        guard case .openRouter(let options, _) = providerOptions else { return nil }
        return options
    }

    /// 공백이 아닌 reasoning effort 원본 값.
    nonisolated var reasoningEffort: String? {
        switch providerOptions {
        case .openAI(let effort), .xAI(let effort), .openRouter(_, let effort):
            return effort
        case .none, .gemini:
            return nil
        }
    }

    /// Gemini 전용 thinkingConfig 원본 값.
    nonisolated var geminiThinkingConfig: String? {
        guard case .gemini(let config) = providerOptions else { return nil }
        return config
    }

    /// 현재 프로바이더/모델/reasoning 설정이 `temperature`를 지원하는지 여부.
    nonisolated var supportsTemperatureParameter: Bool {
        guard provider.supportsReasoningEffort else { return true }

        let modelIdentifier = normalizedModelIdentifier
        if Self.isOpenAIOSeriesReasoningModel(modelIdentifier) {
            return false
        }

        if let effort = effectiveReasoningEffort {
            return effort.lowercased() == "none"
        }

        if Self.isOpenAIGPT5ReasoningModel(modelIdentifier) {
            return false
        }

        return true
    }

    /// 요청 종류(`chat` / `translation`)에 맞는 유효 `temperature`.
    /// reasoning 모델 호환성 제약으로 전송하면 안 되는 경우 `nil`을 반환합니다.
    nonisolated func effectiveTemperature(for kind: AIRequestKind) -> Double? {
        guard supportsTemperatureParameter else { return nil }
        switch kind {
        case .chat:
            return temperature
        case .translation:
            return translationTemperature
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
        case .xai:
            return "grok-4.7"
        case .openrouter:
            return "openai/gpt-4o"
        case .gemini:
            return "gemini-2.5-flash-lite"
        case .ollama:
            return "llama2"
        }
    }

    nonisolated var effectiveBaseURL: URL {
        customBaseURL ?? provider.baseURL
    }

    // MARK: - Option Normalization & Reasoning Model Detection

    nonisolated private static func normalizedProviderOptions(
        _ options: AIProviderOptions
    ) -> AIProviderOptions {
        switch options {
        case .none:
            return .none
        case .openAI(let effort):
            return .openAI(reasoningEffort: trimmedNonEmpty(effort))
        case .xAI(let effort):
            return .xAI(reasoningEffort: trimmedNonEmpty(effort))
        case .openRouter(let routing, let effort):
            return .openRouter(
                options: routing,
                reasoningEffort: trimmedNonEmpty(effort)
            )
        case .gemini(let thinking):
            return .gemini(thinkingConfig: trimmedNonEmpty(thinking))
        }
    }

    nonisolated private static func trimmedNonEmpty(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines),
              trimmed.isEmpty == false else {
            return nil
        }
        return trimmed
    }

    nonisolated private var normalizedModelIdentifier: String {
        let trimmed = defaultModel.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let lastSegment = trimmed.split(separator: "/").last {
            return String(lastSegment)
        }
        return trimmed
    }

    nonisolated private static func isOpenAIOSeriesReasoningModel(_ modelID: String) -> Bool {
        let prefixes = ["o1", "o3", "o4"]
        return prefixes.contains { prefix in
            modelID == prefix || modelID.hasPrefix("\(prefix)-")
        }
    }

    nonisolated private static func isOpenAIGPT5ReasoningModel(_ modelID: String) -> Bool {
        let isGPT5 = modelID == "gpt-5"
            || modelID.hasPrefix("gpt-5-")
            || modelID.hasPrefix("gpt-5.")
        return isGPT5 && !modelID.contains("-chat")
    }
}
