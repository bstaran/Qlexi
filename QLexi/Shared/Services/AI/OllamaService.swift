//
//  OllamaService.swift
//  QLexi
//

import Foundation

// MARK: - Ollama Wire Adapter

nonisolated struct OllamaWireAdapter: AIProviderWireAdapter {
    let providerName = "Ollama"

    func makeChatRequest(
        messages: [Message],
        configuration: AIServiceConfiguration,
        stream: Bool,
        requestKind: AIRequestKind
    ) throws -> URLRequest {
        let model = try configuration.requireModel()
        let endpoint = configuration.effectiveBaseURL.appendingPathComponent("v1/chat/completions")

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let trimmedAPIKey = configuration.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedAPIKey.isEmpty {
            request.setValue("Bearer \(trimmedAPIKey)", forHTTPHeaderField: "Authorization")
        }

        let requestBody = OllamaRequest(
            model: model,
            messages: messages.map { message in
                OllamaRequest.Message(
                    role: message.role.rawValue,
                    content: message.content
                )
            },
            temperature: configuration.effectiveTemperature(for: requestKind),
            max_tokens: configuration.maxTokens,
            stream: stream
        )

        do {
            request.httpBody = try JSONEncoder().encode(requestBody)
        } catch {
            throw AIServiceError.encodingError
        }
        return request
    }

    func extractText(from data: Data) throws -> String {
        do {
            let ollamaResponse = try JSONDecoder().decode(OllamaResponse.self, from: data)
            guard let firstChoice = ollamaResponse.choices.first,
                  let content = firstChoice.message.content,
                  !content.isEmpty else {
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

    func errorMessage(statusCode: Int, data: Data) -> String? {
        switch statusCode {
        case 500...599:
            return "Ollama 서버에서 오류가 발생했습니다. 서버가 실행 중인지 확인해주세요."
        default:
            return "알 수 없는 오류가 발생했습니다."
        }
    }
}

// MARK: - Ollama Service

actor OllamaService: AIService {
    let provider: AIProvider = .ollama
    private let transport: AIProviderTransport

    init(configuration: AIServiceConfiguration, session: URLSession = .shared) {
        self.transport = AIProviderTransport(
            provider: .ollama,
            configuration: configuration,
            session: session,
            adapter: OllamaWireAdapter()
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

// MARK: - Ollama DTOs

nonisolated private struct OllamaRequest: Encodable {
    struct Message: Encodable {
        let role: String
        let content: String
    }

    let model: String
    let messages: [Message]
    let temperature: Double?
    let max_tokens: Int
    let stream: Bool
}

nonisolated private struct OllamaResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable {
            let role: String
            let content: String?
        }
        let message: Message
    }

    let choices: [Choice]
}
