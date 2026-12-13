//
//  AIProviderWireAdapter.swift
//  QLexi
//

import Foundation

// MARK: - Wire Adapter

/// Provider-specific HTTP wire format: request assembly and response text extraction.
nonisolated protocol AIProviderWireAdapter: Sendable {
    var providerName: String { get }

    func makeChatRequest(
        messages: [Message],
        configuration: AIServiceConfiguration,
        stream: Bool,
        requestKind: AIRequestKind
    ) throws -> URLRequest

    func extractText(from data: Data) throws -> String

    func extractStreamText(from json: [String: Any]) -> String?

    func errorMessage(statusCode: Int, data: Data) -> String?
}

extension AIProviderWireAdapter {
    nonisolated func makeChatRequest(
        messages: [Message],
        configuration: AIServiceConfiguration,
        stream: Bool
    ) throws -> URLRequest {
        try makeChatRequest(
            messages: messages,
            configuration: configuration,
            stream: stream,
            requestKind: .chat
        )
    }

    nonisolated func errorMessage(statusCode: Int, data: Data) -> String? {
        String(data: data, encoding: .utf8)
    }
}

// MARK: - HTTP Status Mapping

nonisolated enum AIHTTPStatusMapper {
    static func map(
        statusCode: Int,
        data: Data,
        errorMessage: (_ statusCode: Int, _ data: Data) -> String?
    ) -> AIServiceError {
        switch statusCode {
        case 401, 403:
            return .invalidAPIKey
        case 429:
            return .rateLimitExceeded
        default:
            let message = errorMessage(statusCode, data) ?? String(data: data, encoding: .utf8)
            return .serverError(statusCode: statusCode, message: message)
        }
    }
}
