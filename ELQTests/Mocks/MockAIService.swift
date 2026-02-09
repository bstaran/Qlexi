//
//  MockAIService.swift
//  ELQTests
//

import Foundation
@testable import ELQ

actor MockAIService: AIService {

    // MARK: - Properties

    var provider: AIProvider = .claude

    // MARK: - Result Configuration

    var translateResult: String = "번역된 텍스트"
    var explainResult: String = "설명 텍스트"
    var chatResult: String = "응답 텍스트"
    var streamingChunks: [String] = ["안녕", "하세요"]
    var shouldThrowError: AIServiceError?

    // MARK: - Call Tracking

    var translateCallCount = 0
    var explainCallCount = 0
    var chatCallCount = 0
    var translateStreamingCallCount = 0
    var chatStreamingCallCount = 0
    var explainStreamingCallCount = 0

    var lastTranslateText: String?
    var lastTranslateSourceLanguage: String?
    var lastTranslateTargetLanguage: String?
    var lastExplainText: String?
    var lastChatMessages: [Message]?

    // MARK: - AIService Protocol

    func translate(text: String, from sourceLanguage: String, to targetLanguage: String) async throws -> String {
        translateCallCount += 1
        lastTranslateText = text
        lastTranslateSourceLanguage = sourceLanguage
        lastTranslateTargetLanguage = targetLanguage
        if let error = shouldThrowError { throw error }
        return translateResult
    }

    func explain(text: String) async throws -> String {
        explainCallCount += 1
        lastExplainText = text
        if let error = shouldThrowError { throw error }
        return explainResult
    }

    func chat(messages: [Message]) async throws -> String {
        chatCallCount += 1
        lastChatMessages = messages
        if let error = shouldThrowError { throw error }
        return chatResult
    }

    // MARK: - Streaming Methods

    func translateStreaming(
        text: String,
        from sourceLanguage: String,
        to targetLanguage: String
    ) async throws -> AsyncStream<String> {
        translateStreamingCallCount += 1
        if let error = shouldThrowError { throw error }
        let chunks = streamingChunks
        return AsyncStream { continuation in
            for chunk in chunks {
                continuation.yield(chunk)
            }
            continuation.finish()
        }
    }

    func chatStreaming(messages: [Message]) async throws -> AsyncStream<String> {
        chatStreamingCallCount += 1
        if let error = shouldThrowError { throw error }
        let chunks = streamingChunks
        return AsyncStream { continuation in
            for chunk in chunks {
                continuation.yield(chunk)
            }
            continuation.finish()
        }
    }

    func explainStreaming(text: String) async throws -> AsyncStream<String> {
        explainStreamingCallCount += 1
        if let error = shouldThrowError { throw error }
        let chunks = streamingChunks
        return AsyncStream { continuation in
            for chunk in chunks {
                continuation.yield(chunk)
            }
            continuation.finish()
        }
    }

    // MARK: - Reset

    func reset() {
        translateResult = "번역된 텍스트"
        explainResult = "설명 텍스트"
        chatResult = "응답 텍스트"
        streamingChunks = ["안녕", "하세요"]
        shouldThrowError = nil

        translateCallCount = 0
        explainCallCount = 0
        chatCallCount = 0
        translateStreamingCallCount = 0
        chatStreamingCallCount = 0
        explainStreamingCallCount = 0

        lastTranslateText = nil
        lastTranslateSourceLanguage = nil
        lastTranslateTargetLanguage = nil
        lastExplainText = nil
        lastChatMessages = nil
    }
}
