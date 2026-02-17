//
//  ClaudeService.swift
//  ELQ
//

import Foundation

// MARK: - Claude Service Implementation

actor ClaudeService: AIService {
    let provider: AIProvider = .claude
    private let configuration: AIServiceConfiguration
    private let session: URLSession

    init(configuration: AIServiceConfiguration, session: URLSession = .shared) {
        self.configuration = configuration
        self.session = session
    }

    // MARK: - Non-Streaming Methods

    func translate(text: String, from sourceLanguage: String, to targetLanguage: String) async throws -> String {
        let prompt = translationPrompt(sourceLanguage: sourceLanguage, targetLanguage: targetLanguage, text: text)
        let messages = [
            Message(role: .user, content: prompt)
        ]
        return try await chat(messages: messages)
    }

    func explain(text: String) async throws -> String {
        let systemPrompt = "You are a language teacher. Explain the meaning, grammar, and usage of the given text in detail. Respond in Korean."
        let messages = [
            Message(role: .system, content: systemPrompt),
            Message(role: .user, content: text)
        ]
        return try await chat(messages: messages)
    }

    func chat(messages: [Message]) async throws -> String {
        var request = URLRequest(url: configuration.provider.baseURL.appendingPathComponent("messages"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(configuration.apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let systemMessage = messages.first { $0.role == .system }?.content
        let chatMessages = messages.filter { $0.role != .system }.map { message in
            ["role": message.role.rawValue, "content": message.content]
        }

        var body: [String: Any] = [
            "model": configuration.defaultModel,
            "max_tokens": configuration.maxTokens,
            "messages": chatMessages
        ]

        if let system = systemMessage {
            body["system"] = system
        }

        guard let httpBody = try? JSONSerialization.data(withJSONObject: body) else {
            throw AIServiceError.encodingError
        }
        request.httpBody = httpBody

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIServiceError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200:
            return try parseClaudeResponse(data)
        case 401:
            throw AIServiceError.invalidAPIKey
        case 429:
            throw AIServiceError.rateLimitExceeded
        default:
            let message = String(data: data, encoding: .utf8)
            throw AIServiceError.serverError(statusCode: httpResponse.statusCode, message: message)
        }
    }

    // MARK: - Streaming Methods

    func translateStreaming(
        text: String,
        from sourceLanguage: String,
        to targetLanguage: String
    ) async throws -> AsyncStream<String> {
        let prompt = translationPrompt(sourceLanguage: sourceLanguage, targetLanguage: targetLanguage, text: text)
        let messages = [Message(role: .user, content: prompt)]
        return try await chatStreaming(messages: messages)
    }

    func explainStreaming(text: String) async throws -> AsyncStream<String> {
        let systemPrompt = "You are a language teacher. Explain the meaning, grammar, and usage of the given text in detail. Respond in Korean."
        let messages = [
            Message(role: .system, content: systemPrompt),
            Message(role: .user, content: text)
        ]
        return try await chatStreaming(messages: messages)
    }

    func chatStreaming(messages: [Message]) async throws -> AsyncStream<String> {
        var request = URLRequest(url: configuration.provider.baseURL.appendingPathComponent("messages"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(configuration.apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let systemMessage = messages.first { $0.role == .system }?.content
        let chatMessages = messages.filter { $0.role != .system }.map { message in
            ["role": message.role.rawValue, "content": message.content]
        }

        var body: [String: Any] = [
            "model": configuration.defaultModel,
            "max_tokens": configuration.maxTokens,
            "messages": chatMessages,
            "stream": true
        ]

        if let system = systemMessage {
            body["system"] = system
        }

        guard let httpBody = try? JSONSerialization.data(withJSONObject: body) else {
            throw AIServiceError.encodingError
        }
        request.httpBody = httpBody

        let (bytes, response) = try await session.bytes(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIServiceError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            var errorData = Data()
            for try await byte in bytes {
                errorData.append(byte)
            }
            switch httpResponse.statusCode {
            case 401:
                throw AIServiceError.invalidAPIKey
            case 429:
                throw AIServiceError.rateLimitExceeded
            default:
                let message = String(data: errorData, encoding: .utf8)
                throw AIServiceError.serverError(statusCode: httpResponse.statusCode, message: message)
            }
        }

        return StreamingResponseParser.parseSSEStream(
            bytes: bytes,
            providerName: "Claude"
        ) { json in
            guard let type = json["type"] as? String,
                  type == "content_block_delta",
                  let delta = json["delta"] as? [String: Any],
                  let text = delta["text"] as? String else {
                return nil
            }
            return text
        }
    }

    // MARK: - Private Methods

    private func parseClaudeResponse(_ data: Data) throws -> String {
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
}
