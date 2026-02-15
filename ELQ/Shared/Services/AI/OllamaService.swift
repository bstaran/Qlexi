//
//  OllamaService.swift
//  ELQ
//

import Foundation

// MARK: - Ollama Service Implementation

actor OllamaService: AIService {
    let provider: AIProvider = .ollama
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
        let baseURL = configuration.effectiveBaseURL
        let endpoint = baseURL.appendingPathComponent("v1/chat/completions")

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let trimmedAPIKey = configuration.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedAPIKey.isEmpty {
            request.setValue("Bearer \(trimmedAPIKey)", forHTTPHeaderField: "Authorization")
        }

        let requestBody = OllamaRequest(
            model: configuration.defaultModel,
            messages: messages.map { message in
                OllamaRequest.Message(
                    role: message.role.rawValue,
                    content: message.content
                )
            },
            temperature: configuration.temperature,
            max_tokens: configuration.maxTokens,
            stream: false
        )

        do {
            request.httpBody = try JSONEncoder().encode(requestBody)
        } catch {
            throw AIServiceError.encodingError
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw AIServiceError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIServiceError.invalidResponse
        }

        switch httpResponse.statusCode {
        case 200:
            do {
                let ollamaResponse = try JSONDecoder().decode(OllamaResponse.self, from: data)
                guard let firstChoice = ollamaResponse.choices.first,
                      let content = firstChoice.message.content,
                      !content.isEmpty else {
                    throw AIServiceError.invalidResponse
                }
                return content
            } catch {
                throw AIServiceError.decodingError(error)
            }

        case 401:
            throw AIServiceError.invalidAPIKey

        case 429:
            throw AIServiceError.rateLimitExceeded

        case 500...599:
            throw AIServiceError.serverError(
                statusCode: httpResponse.statusCode,
                message: "Ollama 서버에서 오류가 발생했습니다. 서버가 실행 중인지 확인해주세요."
            )

        default:
            throw AIServiceError.serverError(
                statusCode: httpResponse.statusCode,
                message: "알 수 없는 오류가 발생했습니다."
            )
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
        let baseURL = configuration.effectiveBaseURL
        let endpoint = baseURL.appendingPathComponent("v1/chat/completions")

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let trimmedAPIKey = configuration.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedAPIKey.isEmpty {
            request.setValue("Bearer \(trimmedAPIKey)", forHTTPHeaderField: "Authorization")
        }

        let requestBody = OllamaRequest(
            model: configuration.defaultModel,
            messages: messages.map { message in
                OllamaRequest.Message(
                    role: message.role.rawValue,
                    content: message.content
                )
            },
            temperature: configuration.temperature,
            max_tokens: configuration.maxTokens,
            stream: true
        )

        do {
            request.httpBody = try JSONEncoder().encode(requestBody)
        } catch {
            throw AIServiceError.encodingError
        }

        let bytes: URLSession.AsyncBytes
        let response: URLResponse
        do {
            (bytes, response) = try await session.bytes(for: request)
        } catch {
            throw AIServiceError.networkError(error)
        }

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
            case 500...599:
                throw AIServiceError.serverError(
                    statusCode: httpResponse.statusCode,
                    message: "Ollama 서버에서 오류가 발생했습니다. 서버가 실행 중인지 확인해주세요."
                )
            default:
                throw AIServiceError.serverError(
                    statusCode: httpResponse.statusCode,
                    message: "알 수 없는 오류가 발생했습니다."
                )
            }
        }

        return StreamingResponseParser.parseSSEStream(
            bytes: bytes,
            providerName: "Ollama"
        ) { json in
            guard let choices = json["choices"] as? [[String: Any]],
                  let firstChoice = choices.first,
                  let delta = firstChoice["delta"] as? [String: Any],
                  let content = delta["content"] as? String else {
                return nil
            }
            return content
        }
    }

    // MARK: - Private Types

    private struct OllamaRequest: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }

        let model: String
        let messages: [Message]
        let temperature: Double
        let max_tokens: Int
        let stream: Bool

        enum CodingKeys: String, CodingKey {
            case model
            case messages
            case temperature
            case max_tokens
            case stream
        }
    }

    private struct OllamaResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let role: String
                let content: String?
            }
            let message: Message
        }

        let choices: [Choice]
    }
}
