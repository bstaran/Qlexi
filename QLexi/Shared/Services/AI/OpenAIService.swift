//
//  OpenAIService.swift
//  QLexi
//

import Foundation

// MARK: - OpenAI Wire Adapter

nonisolated struct OpenAIWireAdapter: AIProviderWireAdapter {
    let providerName: String

    init(provider: AIProvider = .openai) {
        self.providerName = provider.displayName
    }

    func makeChatRequest(
        messages: [Message],
        configuration: AIServiceConfiguration,
        stream: Bool,
        requestKind: AIRequestKind
    ) throws -> URLRequest {
        let model = try configuration.requireModel()
        var request = URLRequest(
            url: configuration.effectiveBaseURL.appendingPathComponent("chat/completions")
        )
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let trimmedKey = configuration.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedKey.isEmpty == false {
            request.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")
        }
        applyOpenRouterHeadersIfNeeded(to: &request, provider: configuration.provider)

        let chatMessages = messages.map { message in
            ["role": message.role.rawValue, "content": message.content]
        }

        var body: [String: Any] = [
            "model": model,
            "max_tokens": configuration.maxTokens,
            "messages": chatMessages
        ]

        if let temperature = configuration.effectiveTemperature(for: requestKind) {
            body["temperature"] = temperature
        }

        if stream {
            body["stream"] = true
        }

        if configuration.provider == .openrouter,
           let providerBody = configuration.openRouterOptions?.providerBody() {
            body["provider"] = providerBody
        }

        if let reasoningEffort = configuration.effectiveReasoningEffort {
            if configuration.provider == .xai {
                body["reasoning_effort"] = reasoningEffort
            } else {
                body["reasoning"] = ["effort": reasoningEffort]
            }
        }

        guard let httpBody = try? JSONSerialization.data(withJSONObject: body) else {
            throw AIServiceError.encodingError
        }
        request.httpBody = httpBody
        return request
    }

    func extractText(from data: Data) throws -> String {
        struct OpenAIResponse: Decodable {
            struct Choice: Decodable {
                struct Message: Decodable {
                    let content: String
                }
                let message: Message
            }
            let choices: [Choice]
        }

        do {
            let response = try JSONDecoder().decode(OpenAIResponse.self, from: data)
            guard let content = response.choices.first?.message.content else {
                throw AIServiceError.invalidResponse
            }
            return content
        } catch let error as AIServiceError {
            throw error
        } catch {
            throw AIServiceError.decodingError(error)
        }
    }

    func extractStreamText(from json: [String: Any]) -> String? {
        guard let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let delta = firstChoice["delta"] as? [String: Any],
              let content = delta["content"] as? String else {
            return nil
        }
        return content
    }

    private func applyOpenRouterHeadersIfNeeded(to request: inout URLRequest, provider: AIProvider) {
        guard provider == .openrouter else { return }

        let siteURL = Bundle.main.bundleIdentifier.map { "https://\($0)" } ?? "https://github.com/bstaran/Qlexi"
        let appName = (Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String)
            ?? "Qlexi"
        request.setValue(siteURL, forHTTPHeaderField: "HTTP-Referer")
        request.setValue(appName, forHTTPHeaderField: "X-OpenRouter-Title")
    }
}

// MARK: - OpenAI Service

actor OpenAIService: AIService {
    let provider: AIProvider
    private let transport: AIProviderTransport

    init(configuration: AIServiceConfiguration, session: URLSession = .shared) {
        let resolvedProvider = configuration.provider.usesOpenAICompatibleChatCompletions
            ? configuration.provider
            : .openai
        self.provider = resolvedProvider
        self.transport = AIProviderTransport(
            provider: resolvedProvider,
            configuration: configuration,
            session: session,
            adapter: OpenAIWireAdapter(provider: resolvedProvider)
        )
    }

    func chat(messages: [Message]) async throws -> String {
        try await chat(messages: messages, kind: .chat)
    }

    func chat(messages: [Message], kind: AIRequestKind) async throws -> String {
        try await transport.chat(messages: messages, kind: kind)
    }

    func chatStreaming(messages: [Message]) async throws -> AsyncStream<String> {
        try await chatStreaming(messages: messages, kind: .chat)
    }

    func chatStreaming(messages: [Message], kind: AIRequestKind) async throws -> AsyncStream<String> {
        try await transport.chatStreaming(messages: messages, kind: kind)
    }
}
