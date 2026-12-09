//
//  AIProviderTransport.swift
//  QLexi
//

import Foundation

// MARK: - Provider Transport

/// Shared HTTP I/O, status mapping, and SSE streaming for AI providers.
actor AIProviderTransport {
    let provider: AIProvider
    private let configuration: AIServiceConfiguration
    private let session: URLSession
    private let adapter: any AIProviderWireAdapter

    init(
        provider: AIProvider,
        configuration: AIServiceConfiguration,
        session: URLSession,
        adapter: any AIProviderWireAdapter
    ) {
        self.provider = provider
        self.configuration = configuration
        self.session = session
        self.adapter = adapter
    }

    // MARK: - Chat

    func chat(messages: [Message], kind: AIRequestKind = .chat) async throws -> String {
        let request = try adapter.makeChatRequest(
            messages: messages,
            configuration: configuration,
            stream: false,
            requestKind: kind
        )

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

        guard httpResponse.statusCode == 200 else {
            throw AIHTTPStatusMapper.map(
                statusCode: httpResponse.statusCode,
                data: data,
                errorMessage: adapter.errorMessage
            )
        }

        do {
            return try adapter.extractText(from: data)
        } catch let error as AIServiceError {
            throw error
        } catch {
            throw AIServiceError.decodingError(error)
        }
    }

    func chatStreaming(messages: [Message], kind: AIRequestKind = .chat) async throws -> AsyncStream<String> {
        let request = try adapter.makeChatRequest(
            messages: messages,
            configuration: configuration,
            stream: true,
            requestKind: kind
        )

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

        try await StreamingResponseParser.validateStreamingResponse(
            httpResponse,
            bytes: bytes,
            parseErrorMessage: { [adapter] data in
                adapter.errorMessage(statusCode: httpResponse.statusCode, data: data)
            }
        )

        let extractStreamText = adapter.extractStreamText
        let providerName = adapter.providerName
        return StreamingResponseParser.parseSSEStream(
            bytes: bytes,
            providerName: providerName,
            extractText: extractStreamText
        )
    }
}
