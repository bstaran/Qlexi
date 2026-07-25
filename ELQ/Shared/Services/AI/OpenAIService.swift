//
//  OpenAIService.swift
//  ELQ
//

import Foundation

// MARK: - OpenAI Wire Adapter

struct OpenAIWireAdapter: AIProviderWireAdapter {
    let providerName = "OpenAI"

    func makeChatRequest(
        messages: [Message],
        configuration: AIServiceConfiguration,
        stream: Bool
    ) throws -> URLRequest {
        var request = URLRequest(
            url: configuration.effectiveBaseURL.appendingPathComponent("chat/completions")
        )
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let trimmedKey = configuration.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedKey.isEmpty == false {
            request.setValue("Bearer \(trimmedKey)", forHTTPHeaderField: "Authorization")
        }

        let chatMessages = messages.map { message in
            ["role": message.role.rawValue, "content": message.content]
        }

        var body: [String: Any] = [
            "model": configuration.defaultModel,
            "max_tokens": configuration.maxTokens,
            "temperature": configuration.temperature,
            "messages": chatMessages
        ]

        if stream {
            body["stream"] = true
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
}

// MARK: - OpenAI Service

actor OpenAIService: AIService {
    let provider: AIProvider = .openai
    private let transport: AIProviderTransport

    init(configuration: AIServiceConfiguration, session: URLSession = .shared) {
        self.transport = AIProviderTransport(
            provider: .openai,
            configuration: configuration,
            session: session,
            adapter: OpenAIWireAdapter()
        )
    }

    func chat(messages: [Message]) async throws -> String {
        try await transport.chat(messages: messages)
    }

    func chatStreaming(messages: [Message]) async throws -> AsyncStream<String> {
        try await transport.chatStreaming(messages: messages)
    }
}
