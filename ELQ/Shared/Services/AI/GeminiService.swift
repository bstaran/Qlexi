//
//  GeminiService.swift
//  ELQ
//

import Foundation

// MARK: - Gemini Wire Adapter

struct GeminiWireAdapter: AIProviderWireAdapter {
    let providerName = "Gemini"

    func makeChatRequest(
        messages: [Message],
        configuration: AIServiceConfiguration,
        stream: Bool
    ) throws -> URLRequest {
        let action = stream ? "streamGenerateContent" : "generateContent"
        let baseURLString =
            "\(configuration.effectiveBaseURL.absoluteString)/models/\(configuration.defaultModel):\(action)"

        let url: URL
        if stream {
            guard var urlComponents = URLComponents(string: baseURLString) else {
                throw AIServiceError.invalidResponse
            }
            urlComponents.queryItems = [URLQueryItem(name: "alt", value: "sse")]
            guard let streamURL = urlComponents.url else {
                throw AIServiceError.invalidResponse
            }
            url = streamURL
        } else {
            guard let nonStreamURL = URL(string: baseURLString) else {
                throw AIServiceError.invalidResponse
            }
            url = nonStreamURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(configuration.apiKey, forHTTPHeaderField: "x-goog-api-key")

        let contents = Self.convertToGeminiContents(messages: messages)

        var generationConfig: [String: Any] = [
            "maxOutputTokens": configuration.maxTokens,
            "temperature": configuration.temperature
        ]
        if let thinkingConfig = configuration.geminiThinkingConfigPayload {
            generationConfig["thinkingConfig"] = thinkingConfig
        }

        let body: [String: Any] = [
            "contents": contents,
            "generationConfig": generationConfig
        ]

        guard let httpBody = try? JSONSerialization.data(withJSONObject: body) else {
            throw AIServiceError.encodingError
        }
        request.httpBody = httpBody
        return request
    }

    func extractText(from data: Data) throws -> String {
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

    func extractStreamText(from json: [String: Any]) -> String? {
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

    func errorMessage(statusCode: Int, data: Data) -> String? {
        if let parsed = Self.parseGeminiErrorMessage(data) {
            return parsed
        }
        return String(data: data, encoding: .utf8)
    }

    private static func convertToGeminiContents(messages: [Message]) -> [[String: Any]] {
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

    private static func parseGeminiErrorMessage(_ data: Data) -> String? {
        do {
            let response = try JSONDecoder().decode(GeminiErrorResponse.self, from: data)
            return response.error.message
        } catch {
            return nil
        }
    }
}

// MARK: - Gemini Service

actor GeminiService: AIService {
    let provider: AIProvider = .gemini
    private let transport: AIProviderTransport

    init(configuration: AIServiceConfiguration, session: URLSession = .shared) {
        self.transport = AIProviderTransport(
            provider: .gemini,
            configuration: configuration,
            session: session,
            adapter: GeminiWireAdapter()
        )
    }

    func chat(messages: [Message]) async throws -> String {
        try await transport.chat(messages: messages)
    }

    func chatStreaming(messages: [Message]) async throws -> AsyncStream<String> {
        try await transport.chatStreaming(messages: messages)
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
