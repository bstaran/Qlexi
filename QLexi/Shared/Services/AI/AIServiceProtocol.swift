//
//  AIServiceProtocol.swift
//  QLexi
//

import Foundation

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

    /// 요청 종류(일반 대화 / 번역)를 지정해 응답을 생성합니다.
    func chat(messages: [Message], kind: AIRequestKind) async throws -> String

    // MARK: - Streaming Methods

    /// 텍스트를 지정된 언어로 스트리밍 번역합니다.
    func translateStreaming(
        text: String,
        from sourceLanguage: String,
        to targetLanguage: String
    ) async throws -> AsyncStream<String>

    /// 대화 메시지를 기반으로 스트리밍 응답을 생성합니다.
    func chatStreaming(messages: [Message]) async throws -> AsyncStream<String>

    /// 요청 종류(일반 대화 / 번역)를 지정해 스트리밍 응답을 생성합니다.
    func chatStreaming(messages: [Message], kind: AIRequestKind) async throws -> AsyncStream<String>

    /// 텍스트의 의미와 문법을 스트리밍으로 설명합니다.
    func explainStreaming(text: String) async throws -> AsyncStream<String>
}

// MARK: - Translation / Explain Defaults

nonisolated private let aiServiceExplainSystemPrompt =
    "You are a language teacher. Explain the meaning, grammar, and usage of the given text in detail. Respond in Korean."

extension AIService {
    func chat(messages: [Message], kind: AIRequestKind) async throws -> String {
        try await chat(messages: messages)
    }

    func chatStreaming(messages: [Message], kind: AIRequestKind) async throws -> AsyncStream<String> {
        try await chatStreaming(messages: messages)
    }

    func translate(text: String, from sourceLanguage: String, to targetLanguage: String) async throws -> String {
        let messages = translationMessages(
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage,
            text: text
        )
        return try await chat(messages: messages, kind: .translation)
    }

    func explain(text: String) async throws -> String {
        let messages = [
            Message(role: .system, content: aiServiceExplainSystemPrompt),
            Message(role: .user, content: text)
        ]
        return try await chat(messages: messages)
    }

    func translateStreaming(
        text: String,
        from sourceLanguage: String,
        to targetLanguage: String
    ) async throws -> AsyncStream<String> {
        let messages = translationMessages(
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage,
            text: text
        )
        return try await chatStreaming(messages: messages, kind: .translation)
    }

    func explainStreaming(text: String) async throws -> AsyncStream<String> {
        let messages = [
            Message(role: .system, content: aiServiceExplainSystemPrompt),
            Message(role: .user, content: text)
        ]
        return try await chatStreaming(messages: messages)
    }
}
