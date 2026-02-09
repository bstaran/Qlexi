//
//  AIService.swift
//  ELQ
//

import Foundation

// MARK: - AI Provider

enum AIProvider: String, CaseIterable, Codable, Identifiable, Sendable {
    case claude
    case openai
    case gemini
    case ollama

    nonisolated var id: String { rawValue }

    nonisolated var displayName: String {
        switch self {
        case .claude: return "Claude"
        case .openai: return "OpenAI"
        case .gemini: return "Gemini"
        case .ollama: return "Ollama"
        }
    }

    nonisolated var baseURL: URL {
        switch self {
        case .claude:
            return URL(string: "https://api.anthropic.com/v1")!
        case .openai:
            return URL(string: "https://api.openai.com/v1")!
        case .gemini:
            return URL(string: "https://generativelanguage.googleapis.com/v1beta")!
        case .ollama:
            return URL(string: "http://localhost:11434")!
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
    case streamingError(String)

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
        case .streamingError(let message):
            return "스트리밍 오류: \(message)"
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

    // MARK: - Streaming Methods

    /// 텍스트를 지정된 언어로 스트리밍 번역합니다.
    func translateStreaming(
        text: String,
        from sourceLanguage: String,
        to targetLanguage: String
    ) async throws -> AsyncStream<String>

    /// 대화 메시지를 기반으로 스트리밍 응답을 생성합니다.
    func chatStreaming(messages: [Message]) async throws -> AsyncStream<String>

    /// 텍스트의 의미와 문법을 스트리밍으로 설명합니다.
    func explainStreaming(text: String) async throws -> AsyncStream<String>
}

// MARK: - AI Service Configuration

struct AIServiceConfiguration: Sendable {
    let apiKey: String
    let provider: AIProvider
    let model: String?
    let maxTokens: Int
    let temperature: Double
    let customBaseURL: URL?

    init(
        apiKey: String,
        provider: AIProvider,
        model: String? = nil,
        maxTokens: Int = 4096,
        temperature: Double = 0.7,
        customBaseURL: URL? = nil
    ) {
        self.apiKey = apiKey
        self.provider = provider
        self.model = model
        self.maxTokens = maxTokens
        self.temperature = temperature
        self.customBaseURL = customBaseURL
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
        case .gemini:
            return "gemini-2.5-flash-lite"
        case .ollama:
            return "llama2"
        }
    }

    nonisolated var effectiveBaseURL: URL {
        return customBaseURL ?? provider.baseURL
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
        case .ollama:
            return OllamaService(configuration: configuration)
        }
    }
}

private nonisolated func translationPrompt(sourceLanguage: String, targetLanguage: String, text: String) -> String {
    let trimmedSource = sourceLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
    let trimmedTarget = targetLanguage.trimmingCharacters(in: .whitespacesAndNewlines)
    let normalizedSource = trimmedSource.lowercased()
    let normalizedTarget = trimmedTarget.lowercased()

    let sourceCode = (normalizedSource.isEmpty || normalizedSource == "auto") ? "auto" : trimmedSource
    let targetCode = normalizedTarget.isEmpty ? "en" : trimmedTarget

    func languageName(for code: String) -> String {
        switch code.lowercased() {
        case "auto":
            return "auto-detected language"
        case "ko":
            return "Korean"
        case "en":
            return "English"
        case "ja":
            return "Japanese"
        case "zh-hans":
            return "Chinese (Simplified)"
        case "es":
            return "Spanish"
        case "fr":
            return "French"
        case "de":
            return "German"
        default:
            return code
        }
    }

    let sourceName = languageName(for: sourceCode)
    let targetName = languageName(for: targetCode)

    return """
You are a professional \(sourceName) (\(sourceCode)) to \(targetName) (\(targetCode)) translator. Your goal is to accurately convey the meaning and nuances of the original \(sourceName) text while adhering to \(targetName) grammar, vocabulary, and cultural sensitivities.
Produce only the \(targetName) translation, without any additional explanations or commentary. Please translate the following \(sourceName) text into \(targetName):

\(text)
"""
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

        return AsyncStream<String> { continuation in
            let task = Task {
                do {
                    for try await line in bytes.lines {
                        if Task.isCancelled { break }

                        guard line.hasPrefix("data: ") else { continue }
                        let jsonString = String(line.dropFirst(6))

                        if jsonString == "[DONE]" { break }

                        guard let data = jsonString.data(using: .utf8),
                              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                              let type = json["type"] as? String else {
                            continue
                        }

                        if type == "content_block_delta",
                           let delta = json["delta"] as? [String: Any],
                           let text = delta["text"] as? String {
                            continuation.yield(text)
                        }
                    }
                } catch {
                    #if DEBUG
                    print("[DEBUG] Claude streaming error: \(error.localizedDescription)")
                    #endif
                }
                continuation.finish()
            }

            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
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

// MARK: - OpenAI Service Implementation

actor OpenAIService: AIService {
    let provider: AIProvider = .openai
    private let configuration: AIServiceConfiguration
    private let session: URLSession

    init(configuration: AIServiceConfiguration) {
        self.configuration = configuration
        self.session = URLSession.shared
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
            "messages": chatMessages,
            "stream": true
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
            case 401:
                throw AIServiceError.invalidAPIKey
            case 429:
                throw AIServiceError.rateLimitExceeded
            default:
                let message = String(data: errorData, encoding: .utf8)
                throw AIServiceError.serverError(statusCode: httpResponse.statusCode, message: message)
            }
        }

        return AsyncStream<String> { continuation in
            let task = Task {
                do {
                    for try await line in bytes.lines {
                        if Task.isCancelled { break }

                        guard line.hasPrefix("data: ") else { continue }
                        let jsonString = String(line.dropFirst(6))

                        if jsonString == "[DONE]" { break }

                        guard let data = jsonString.data(using: .utf8),
                              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                              let choices = json["choices"] as? [[String: Any]],
                              let firstChoice = choices.first,
                              let delta = firstChoice["delta"] as? [String: Any],
                              let content = delta["content"] as? String else {
                            continue
                        }

                        continuation.yield(content)
                    }
                } catch {
                    #if DEBUG
                    print("[DEBUG] OpenAI streaming error: \(error.localizedDescription)")
                    #endif
                }
                continuation.finish()
            }

            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
        }
    }

    // MARK: - Private Methods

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
        var urlComponents = URLComponents(string: baseURLString)
        urlComponents?.queryItems = [
            URLQueryItem(name: "key", value: configuration.apiKey),
            URLQueryItem(name: "alt", value: "sse")
        ]

        guard let url = urlComponents?.url else {
            throw AIServiceError.invalidResponse
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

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

        return AsyncStream<String> { continuation in
            let task = Task {
                do {
                    for try await line in bytes.lines {
                        if Task.isCancelled { break }

                        guard line.hasPrefix("data: ") else { continue }
                        let jsonString = String(line.dropFirst(6))

                        guard let data = jsonString.data(using: .utf8),
                              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                              let candidates = json["candidates"] as? [[String: Any]],
                              let firstCandidate = candidates.first,
                              let content = firstCandidate["content"] as? [String: Any],
                              let parts = content["parts"] as? [[String: Any]],
                              let firstPart = parts.first,
                              let text = firstPart["text"] as? String else {
                            continue
                        }

                        continuation.yield(text)
                    }
                } catch {
                    #if DEBUG
                    print("[DEBUG] Gemini streaming error: \(error.localizedDescription)")
                    #endif
                }
                continuation.finish()
            }

            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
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

// MARK: - Ollama Service Implementation

actor OllamaService: AIService {
    let provider: AIProvider = .ollama
    private let configuration: AIServiceConfiguration
    private let session: URLSession

    init(configuration: AIServiceConfiguration) {
        self.configuration = configuration
        self.session = URLSession.shared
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

        let (data, response) = try await session.data(for: request)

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

        return AsyncStream<String> { continuation in
            let task = Task {
                do {
                    for try await line in bytes.lines {
                        if Task.isCancelled { break }

                        guard line.hasPrefix("data: ") else { continue }
                        let jsonString = String(line.dropFirst(6))

                        if jsonString == "[DONE]" { break }

                        guard let data = jsonString.data(using: .utf8),
                              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                              let choices = json["choices"] as? [[String: Any]],
                              let firstChoice = choices.first,
                              let delta = firstChoice["delta"] as? [String: Any],
                              let content = delta["content"] as? String else {
                            continue
                        }

                        continuation.yield(content)
                    }
                } catch {
                    #if DEBUG
                    print("[DEBUG] Ollama streaming error: \(error.localizedDescription)")
                    #endif
                }
                continuation.finish()
            }

            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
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
