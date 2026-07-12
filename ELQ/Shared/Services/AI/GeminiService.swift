//
//  GeminiService.swift
//  ELQ
//

import Foundation

// MARK: - Gemini Service Implementation

actor GeminiService: AIService {
    let provider: AIProvider = .gemini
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
        let baseURLString = "\(configuration.provider.baseURL.absoluteString)/models/\(configuration.defaultModel):generateContent"
        guard let url = URL(string: baseURLString) else {
            throw AIServiceError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(configuration.apiKey, forHTTPHeaderField: "x-goog-api-key")

        let contents = convertToGeminiContents(messages: messages)

        let body: [String: Any] = [
            "contents": contents,
            "generationConfig": [
                "maxOutputTokens": configuration.maxTokens,
                "temperature": configuration.temperature
            ]
        ]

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
            return try parseGeminiResponse(data)
        case 401, 403:
            throw AIServiceError.invalidAPIKey
        case 429:
            throw AIServiceError.rateLimitExceeded
        default:
            let message = parseGeminiErrorMessage(data) ?? String(data: data, encoding: .utf8)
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
        let baseURLString = "\(configuration.provider.baseURL.absoluteString)/models/\(configuration.defaultModel):streamGenerateContent"
        guard var urlComponents = URLComponents(string: baseURLString) else {
            throw AIServiceError.invalidResponse
        }
        urlComponents.queryItems = [URLQueryItem(name: "alt", value: "sse")]
        guard let url = urlComponents.url else {
            throw AIServiceError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(configuration.apiKey, forHTTPHeaderField: "x-goog-api-key")

        let contents = convertToGeminiContents(messages: messages)

        let body: [String: Any] = [
            "contents": contents,
            "generationConfig": [
                "maxOutputTokens": configuration.maxTokens,
                "temperature": configuration.temperature
            ]
        ]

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
            case 401, 403:
                throw AIServiceError.invalidAPIKey
            case 429:
                throw AIServiceError.rateLimitExceeded
            default:
                let message = parseGeminiErrorMessage(errorData) ?? String(data: errorData, encoding: .utf8)
                throw AIServiceError.serverError(statusCode: httpResponse.statusCode, message: message)
            }
        }

        return StreamingResponseParser.parseSSEStream(
            bytes: bytes,
            providerName: "Gemini"
        ) { json in
            guard let candidates = json["candidates"] as? [[String: Any]],
                  let firstCandidate = candidates.first,
                  let content = firstCandidate["content"] as? [String: Any],
                  let parts = content["parts"] as? [[String: Any]],
                  let firstPart = parts.first,
                  let text = firstPart["text"] as? String else {
                return nil
            }
            return text
        }
    }

    // MARK: - Private Methods

    private func convertToGeminiContents(messages: [Message]) -> [[String: Any]] {
        var contents: [[String: Any]] = []
        var systemInstruction: String?

        for message in messages {
            switch message.role {
            case .system:
                systemInstruction = message.content
            case .user:
                var text = message.content
                if let system = systemInstruction {
                    text = "\(system)\n\n\(text)"
                    systemInstruction = nil
                }
                contents.append([
                    "role": "user",
                    "parts": [["text": text]]
                ])
            case .assistant:
                contents.append([
                    "role": "model",
                    "parts": [["text": message.content]]
                ])
            }
        }

        return contents
    }

    private func parseGeminiErrorMessage(_ data: Data) -> String? {
        do {
            let response = try JSONDecoder().decode(GeminiErrorResponse.self, from: data)
            return response.error.message
        } catch {
            return nil
        }
    }

    private func parseGeminiResponse(_ data: Data) throws -> String {
        do {
            let response = try JSONDecoder().decode(GeminiResponse.self, from: data)
            guard let content = response.candidates?.first?.content.parts.first?.text else {
                throw AIServiceError.invalidResponse
            }
            return content
        } catch let error as AIServiceError {
            throw error
        } catch {
            throw AIServiceError.decodingError(error)
        }
    }
}

// MARK: - Gemini Response DTOs

nonisolated private struct GeminiErrorResponse: Decodable, Sendable {
    let error: GeminiError
}

nonisolated private struct GeminiError: Decodable, Sendable {
    let message: String
}

nonisolated private struct GeminiResponse: Decodable, Sendable {
    let candidates: [GeminiCandidate]?
}

nonisolated private struct GeminiCandidate: Decodable, Sendable {
    let content: GeminiContent
}

nonisolated private struct GeminiContent: Decodable, Sendable {
    let parts: [GeminiPart]
}

nonisolated private struct GeminiPart: Decodable, Sendable {
    let text: String?
}
