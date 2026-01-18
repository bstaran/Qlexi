//
//  AIService.swift
//  ELQ
//

import Foundation

// MARK: - AI Provider

enum AIProvider: String, CaseIterable, Codable {
    case claude
    case openai
    case gemini

    var displayName: String {
        switch self {
        case .claude: return "Claude"
        case .openai: return "OpenAI"
        case .gemini: return "Gemini"
        }
    }

    var baseURL: URL {
        switch self {
        case .claude:
            return URL(string: "https://api.anthropic.com/v1")!
        case .openai:
            return URL(string: "https://api.openai.com/v1")!
        case .gemini:
            return URL(string: "https://generativelanguage.googleapis.com/v1beta")!
        }
    }
}

// MARK: - AI Service Error

enum AIServiceError: LocalizedError {
    case invalidAPIKey
    case networkError(Error)
    case invalidResponse
    case rateLimitExceeded
    case serverError(statusCode: Int, message: String?)
    case encodingError
    case decodingError(Error)
    case unsupportedProvider
    case contextLengthExceeded
    case cancelled

    var errorDescription: String? {
        switch self {
        case .invalidAPIKey:
            return "유효하지 않은 API 키입니다."
        case .networkError(let error):
            return "네트워크 오류: \(error.localizedDescription)"
        case .invalidResponse:
            return "유효하지 않은 응답입니다."
        case .rateLimitExceeded:
            return "API 요청 한도를 초과했습니다. 잠시 후 다시 시도해주세요."
        case .serverError(let statusCode, let message):
            return "서버 오류 (\(statusCode)): \(message ?? "알 수 없는 오류")"
        case .encodingError:
            return "요청 인코딩 오류입니다."
        case .decodingError(let error):
            return "응답 디코딩 오류: \(error.localizedDescription)"
        case .unsupportedProvider:
            return "지원하지 않는 AI 제공자입니다."
        case .contextLengthExceeded:
            return "컨텍스트 길이 제한을 초과했습니다."
        case .cancelled:
            return "요청이 취소되었습니다."
        }
    }
}

// MARK: - AI Service Protocol

protocol AIService: Actor {
    var provider: AIProvider { get }

    /// 텍스트를 지정된 언어로 번역합니다.
    /// - Parameters:
    ///   - text: 번역할 텍스트
    ///   - sourceLanguage: 원본 언어 (예: "auto", "en", "ja")
    ///   - targetLanguage: 대상 언어 (예: "ko", "en", "ja")
    /// - Returns: 번역된 텍스트
    func translate(text: String, from sourceLanguage: String, to targetLanguage: String) async throws -> String

    /// 텍스트의 의미와 문법을 설명합니다.
    /// - Parameter text: 설명할 텍스트
    /// - Returns: 텍스트에 대한 상세 설명
    func explain(text: String) async throws -> String

    /// 대화 메시지를 기반으로 응답을 생성합니다.
    /// - Parameter messages: 대화 메시지 배열
    /// - Returns: AI의 응답 텍스트
    func chat(messages: [Message]) async throws -> String
}

// MARK: - AI Service Configuration

struct AIServiceConfiguration {
    let apiKey: String
    let provider: AIProvider
    let model: String?
    let maxTokens: Int
    let temperature: Double

    init(
        apiKey: String,
        provider: AIProvider,
        model: String? = nil,
        maxTokens: Int = 4096,
        temperature: Double = 0.7
    ) {
        self.apiKey = apiKey
        self.provider = provider
        self.model = model
        self.maxTokens = maxTokens
        self.temperature = temperature
    }

    var defaultModel: String {
        if let model = model {
            return model
        }
        switch provider {
        case .claude:
            return "claude-sonnet-4-20250514"
        case .openai:
            return "gpt-4o"
        case .gemini:
            return "gemini-2.5-flash-lite"
        }
    }
}

// MARK: - AI Service Factory

enum AIServiceFactory {
    static func create(configuration: AIServiceConfiguration) -> any AIService {
        switch configuration.provider {
        case .claude:
            return ClaudeService(configuration: configuration)
        case .openai:
            return OpenAIService(configuration: configuration)
        case .gemini:
            return GeminiService(configuration: configuration)
        }
    }
}

private func translationPrompt(sourceLanguage: String, targetLanguage: String) -> String {
    let trimmedSource = sourceLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
    let trimmedTarget = targetLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
    let target = trimmedTarget.isEmpty ? "en" : trimmedTarget

    if trimmedSource.isEmpty || trimmedSource.lowercased() == "auto" {
        return "You are a professional translator. Detect the source language and translate the given text to \(target). Only output the translation without any explanation."
    }

    return "You are a professional translator. Translate the given text from \(trimmedSource) to \(target). Only output the translation without any explanation."
}

// MARK: - Claude Service Implementation

actor ClaudeService: AIService {
    let provider: AIProvider = .claude
    private let configuration: AIServiceConfiguration
    private let session: URLSession

    init(configuration: AIServiceConfiguration) {
        self.configuration = configuration
        self.session = URLSession.shared
    }

    func translate(text: String, from sourceLanguage: String, to targetLanguage: String) async throws -> String {
        let systemPrompt = translationPrompt(sourceLanguage: sourceLanguage, targetLanguage: targetLanguage)
        let messages = [
            Message(role: .system, content: systemPrompt),
            Message(role: .user, content: text)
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

// MARK: - OpenAI Service Implementation

actor OpenAIService: AIService {
    let provider: AIProvider = .openai
    private let configuration: AIServiceConfiguration
    private let session: URLSession

    init(configuration: AIServiceConfiguration) {
        self.configuration = configuration
        self.session = URLSession.shared
    }

    func translate(text: String, from sourceLanguage: String, to targetLanguage: String) async throws -> String {
        let systemPrompt = translationPrompt(sourceLanguage: sourceLanguage, targetLanguage: targetLanguage)
        let messages = [
            Message(role: .system, content: systemPrompt),
            Message(role: .user, content: text)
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
        var request = URLRequest(url: configuration.provider.baseURL.appendingPathComponent("chat/completions"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(configuration.apiKey)", forHTTPHeaderField: "Authorization")

        let chatMessages = messages.map { message in
            ["role": message.role.rawValue, "content": message.content]
        }

        let body: [String: Any] = [
            "model": configuration.defaultModel,
            "max_tokens": configuration.maxTokens,
            "temperature": configuration.temperature,
            "messages": chatMessages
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
            return try parseOpenAIResponse(data)
        case 401:
            throw AIServiceError.invalidAPIKey
        case 429:
            throw AIServiceError.rateLimitExceeded
        default:
            let message = String(data: data, encoding: .utf8)
            throw AIServiceError.serverError(statusCode: httpResponse.statusCode, message: message)
        }
    }

    private func parseOpenAIResponse(_ data: Data) throws -> String {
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
}


// MARK: - Gemini Service

actor GeminiService: AIService {
    let provider: AIProvider = .gemini
    private let configuration: AIServiceConfiguration
    private let session: URLSession

    init(configuration: AIServiceConfiguration) {
        self.configuration = configuration
        self.session = URLSession.shared
    }

    func translate(text: String, from sourceLanguage: String, to targetLanguage: String) async throws -> String {
        let systemPrompt = translationPrompt(sourceLanguage: sourceLanguage, targetLanguage: targetLanguage)
        let messages = [
            Message(role: .system, content: systemPrompt),
            Message(role: .user, content: text)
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
        // Gemini API URL 직접 구성 (appendingPathComponent는 콜론을 인코딩함)
        let baseURLString = "\(configuration.provider.baseURL.absoluteString)/models/\(configuration.defaultModel):generateContent"
        var urlComponents = URLComponents(string: baseURLString)
        urlComponents?.queryItems = [URLQueryItem(name: "key", value: configuration.apiKey)]

        guard let url = urlComponents?.url else {
            throw AIServiceError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Convert messages to Gemini format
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
        struct GeminiErrorResponse: Decodable {
            struct GeminiError: Decodable {
                let message: String
            }
            let error: GeminiError
        }

        do {
            let response = try JSONDecoder().decode(GeminiErrorResponse.self, from: data)
            return response.error.message
        } catch {
            return nil
        }
    }

    private func parseGeminiResponse(_ data: Data) throws -> String {
        struct GeminiResponse: Decodable {
            struct Candidate: Decodable {
                struct Content: Decodable {
                    struct Part: Decodable {
                        let text: String?
                    }
                    let parts: [Part]
                }
                let content: Content
            }
            let candidates: [Candidate]?
        }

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
