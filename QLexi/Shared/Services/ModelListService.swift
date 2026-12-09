import Foundation

// MARK: - Error Types

enum ModelListServiceError: LocalizedError {
    case missingAPIKey(provider: AIProvider)
    case invalidBaseURL
    case invalidResponse
    case requestFailed(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .missingAPIKey(let provider):
            return "\(provider.displayName) API 키를 입력하면 모델 목록을 불러올 수 있습니다."
        case .invalidBaseURL:
            return "유효하지 않은 Base URL입니다."
        case .invalidResponse:
            return "모델 목록 응답을 해석할 수 없습니다."
        case .requestFailed(let statusCode):
            return "모델 목록 요청에 실패했습니다. (HTTP \(statusCode))"
        }
    }
}

actor ModelListService {
    nonisolated static let shared = ModelListService()

    private let urlSession: URLSession

    init(urlSession: URLSession = .shared) {
        self.urlSession = urlSession
    }

    // MARK: - Public API

    static func fetchModels(
        provider: AIProvider,
        apiKey: String,
        customBaseURL: URL?
    ) async throws -> [String] {
        try await shared.fetchModels(
            provider: provider,
            apiKey: apiKey,
            customBaseURL: customBaseURL
        )
    }

    func fetchModels(
        provider: AIProvider,
        apiKey: String,
        customBaseURL: URL?
    ) async throws -> [String] {
        let trimmedAPIKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)

        switch provider {
        case .openai, .xai, .openrouter:
            return try await openAICompatibleModels(
                provider: provider,
                apiKey: trimmedAPIKey,
                customBaseURL: customBaseURL
            )
        case .claude:
            return try await anthropicModels(apiKey: trimmedAPIKey)
        case .gemini:
            return try await geminiModels(apiKey: trimmedAPIKey)
        case .ollama:
            return try await ollamaModels(apiKey: trimmedAPIKey, customBaseURL: customBaseURL)
        }
    }

    // MARK: - Provider-Specific Fetchers

    private func openAICompatibleModels(
        provider: AIProvider,
        apiKey: String,
        customBaseURL: URL?
    ) async throws -> [String] {
        let baseURL: URL
        if let customBaseURL {
            baseURL = customBaseURL
        } else {
            guard !apiKey.isEmpty else {
                throw ModelListServiceError.missingAPIKey(provider: provider)
            }
            baseURL = provider.baseURL
        }

        if let scheme = baseURL.scheme?.lowercased(),
           ["http", "https"].contains(scheme) == false {
            throw ModelListServiceError.invalidBaseURL
        }

        let url = baseURL.appendingPathComponent("models")
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        if apiKey.isEmpty == false {
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }
        let data = try await perform(request)
        let response = try JSONDecoder().decode(OpenAIModelListResponse.self, from: data)
        return response.data.map { $0.id }
    }

    private func anthropicModels(apiKey: String) async throws -> [String] {
        guard !apiKey.isEmpty else {
            throw ModelListServiceError.missingAPIKey(provider: .claude)
        }
        var collected: [String] = []
        var nextCursor: String?

        repeat {
            guard var components = URLComponents(string: "https://api.anthropic.com/v1/models") else {
                throw ModelListServiceError.invalidBaseURL
            }
            var items = [URLQueryItem(name: "limit", value: "200")]
            if let cursor = nextCursor {
                items.append(URLQueryItem(name: "after_id", value: cursor))
            }
            components.queryItems = items

            guard let url = components.url else {
                throw ModelListServiceError.invalidBaseURL
            }
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

            let data = try await perform(request)
            let response = try JSONDecoder().decode(AnthropicModelListResponse.self, from: data)
            collected.append(contentsOf: response.data.map { $0.id })

            if response.hasMore, let lastId = response.lastId {
                nextCursor = lastId
            } else {
                nextCursor = nil
            }
        } while nextCursor != nil

        return collected
    }

    private func geminiModels(apiKey: String) async throws -> [String] {
        guard !apiKey.isEmpty else {
            throw ModelListServiceError.missingAPIKey(provider: .gemini)
        }
        var collected: [String] = []
        var pageToken: String?

        repeat {
            guard var components = URLComponents(string: "https://generativelanguage.googleapis.com/v1beta/models") else {
                throw ModelListServiceError.invalidBaseURL
            }
            var items = [
                URLQueryItem(name: "pageSize", value: "200")
            ]
            if let token = pageToken {
                items.append(URLQueryItem(name: "pageToken", value: token))
            }
            components.queryItems = items

            guard let url = components.url else {
                throw ModelListServiceError.invalidBaseURL
            }
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")

            let data = try await perform(request)
            let response = try JSONDecoder().decode(GeminiModelListResponse.self, from: data)
            let models = response.models ?? []

            for model in models {
                if let methods = model.supportedGenerationMethods,
                   methods.contains("generateContent") == false {
                    continue
                }

                if let baseModelId = model.baseModelId, baseModelId.isEmpty == false {
                    collected.append(baseModelId)
                    continue
                }

                let rawName = model.name
                if rawName.hasPrefix("models/") {
                    collected.append(String(rawName.dropFirst("models/".count)))
                } else {
                    collected.append(rawName)
                }
            }

            pageToken = response.nextPageToken
        } while pageToken != nil

        return collected
    }

    private func ollamaModels(apiKey: String, customBaseURL: URL?) async throws -> [String] {
        let baseURL = customBaseURL ?? AIProvider.ollama.baseURL
        guard baseURL.scheme != nil, baseURL.host != nil else {
            throw ModelListServiceError.invalidBaseURL
        }
        let url = baseURL.appendingPathComponent("api/tags")
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        if apiKey.isEmpty == false {
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }

        let data = try await perform(request)
        let response = try JSONDecoder().decode(OllamaModelListResponse.self, from: data)
        return response.models.map { $0.name }
    }

    // MARK: - Network Helper

    private func perform(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await urlSession.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ModelListServiceError.invalidResponse
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw ModelListServiceError.requestFailed(statusCode: httpResponse.statusCode)
        }
        return data
    }
}

// MARK: - Response Models

nonisolated private struct OpenAIModelListResponse: Decodable, Sendable {
    let data: [OpenAIModelItem]
}

nonisolated private struct OpenAIModelItem: Decodable, Sendable {
    let id: String
}

nonisolated private struct AnthropicModelListResponse: Decodable, Sendable {
    let data: [AnthropicModelItem]
    let hasMore: Bool
    let lastId: String?

    private enum CodingKeys: String, CodingKey {
        case data
        case hasMore = "has_more"
        case lastId = "last_id"
    }
}

nonisolated private struct AnthropicModelItem: Decodable, Sendable {
    let id: String
}

nonisolated private struct GeminiModelListResponse: Decodable, Sendable {
    let models: [GeminiModelItem]?
    let nextPageToken: String?
}

nonisolated private struct GeminiModelItem: Decodable, Sendable {
    let name: String
    let baseModelId: String?
    let supportedGenerationMethods: [String]?
}

nonisolated private struct OllamaModelListResponse: Decodable, Sendable {
    let models: [OllamaModelItem]
}

nonisolated private struct OllamaModelItem: Decodable, Sendable {
    let name: String
}
