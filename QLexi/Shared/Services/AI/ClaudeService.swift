//
//  ClaudeService.swift
//  QLexi
//

import Foundation

// MARK: - Claude Wire Adapter

nonisolated struct ClaudeWireAdapter: AIProviderWireAdapter {
    let providerName = "Claude"

    func makeChatRequest(
        messages: [Message],
        configuration: AIServiceConfiguration,
        stream: Bool,
        requestKind: AIRequestKind
    ) throws -> URLRequest {
        let model = try configuration.requireModel()
        var request = URLRequest(url: configuration.effectiveBaseURL.appendingPathComponent("messages"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(configuration.apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let systemParts = messages
            .filter { $0.role == .system }
            .map(\.content)
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        let systemMessage = systemParts.isEmpty ? nil : systemParts.joined(separator: "\n\n")
        let chatMessages = messages.filter { $0.role != .system }.map { message in
            ["role": message.role.rawValue, "content": message.content]
        }

        var body: [String: Any] = [
            "model": model,
            "max_tokens": configuration.maxTokens,
            "messages": chatMessages
        ]

        if let temperature = configuration.effectiveTemperature(for: requestKind) {
            body["temperature"] = min(max(temperature, 0.0), 1.0)
        }

        if stream {
            body["stream"] = true
        }

        if let system = systemMessage {
            body["system"] = system
        }

        guard let httpBody = try? JSONSerialization.data(withJSONObject: body) else {
            throw AIServiceError.encodingError
        }
        request.httpBody = httpBody
        return request
    }

    func extractText(from data: Data) throws -> String {
        struct ClaudeResponse: Decodable {
            struct Content: Decodable {
                let type: String
                let text: String
            }
            let content: [Content]
        }

        do {
            let response = try JSONDecoder().decode(ClaudeResponse.self, from: data)
            guard let text = response.content.first?.text else {
                throw AIServiceError.invalidResponse
            }
            return text
        } catch let error as AIServiceError {
            throw error
        } catch {
            throw AIServiceError.decodingError(error)
        }
    }

    func extractStreamText(from json: [String: Any]) -> String? {
        guard let type = json["type"] as? String,
              type == "content_block_delta",
              let delta = json["delta"] as? [String: Any],
              let text = delta["text"] as? String else {
            return nil
        }
        return text
    }
}

// MARK: - Claude Service

actor ClaudeService: AIService {
    let provider: AIProvider = .claude
    private let transport: AIProviderTransport

    init(configuration: AIServiceConfiguration, session: URLSession = .shared) {
        self.transport = AIProviderTransport(
            provider: .claude,
            configuration: configuration,
            session: session,
            adapter: ClaudeWireAdapter()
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
