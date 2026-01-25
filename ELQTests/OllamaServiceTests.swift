//
//  OllamaServiceTests.swift
//  ELQTests
//

import XCTest
@testable import ELQ

final class OllamaServiceTests: XCTestCase {

    // MARK: - Success Cases

    func testTranslateSuccess() async throws {
        let config = AIServiceConfiguration(
            apiKey: "",
            provider: .ollama,
            model: "llama2",
            maxTokens: 4096,
            temperature: 0.7,
            customBaseURL: nil
        )
        let service = OllamaService(configuration: config)

        let result = try await service.translate(
            text: "Hello",
            from: "en",
            to: "ko"
        )

        XCTAssertFalse(result.isEmpty)
    }

    func testExplainSuccess() async throws {
        let config = AIServiceConfiguration(
            apiKey: "",
            provider: .ollama,
            model: "llama2",
            maxTokens: 4096,
            temperature: 0.7,
            customBaseURL: nil
        )
        let service = OllamaService(configuration: config)

        let result = try await service.explain(text: "Hello")

        XCTAssertFalse(result.isEmpty)
    }

    func testChatSuccess() async throws {
        let config = AIServiceConfiguration(
            apiKey: "",
            provider: .ollama,
            model: "llama2",
            maxTokens: 4096,
            temperature: 0.7,
            customBaseURL: nil
        )
        let service = OllamaService(configuration: config)

        let messages = [
            Message(
                id: UUID(),
                role: .user,
                content: "Hello",
                timestamp: Date()
            )
        ]

        let result = try await service.chat(messages: messages)

        XCTAssertFalse(result.isEmpty)
    }

    // MARK: - Custom URL

    func testCustomBaseURL() async throws {
        let customURL = URL(string: "http://192.168.1.100:11434")
        let config = AIServiceConfiguration(
            apiKey: "",
            provider: .ollama,
            model: "llama2",
            maxTokens: 4096,
            temperature: 0.7,
            customBaseURL: customURL
        )
        let service = OllamaService(configuration: config)

        XCTAssertNotNil(service)
    }

    // MARK: - Error Cases

    func testInvalidURL() async throws {
        let customURL = URL(string: "http://invalid-url:99999")
        let config = AIServiceConfiguration(
            apiKey: "",
            provider: .ollama,
            model: "llama2",
            maxTokens: 4096,
            temperature: 0.7,
            customBaseURL: customURL
        )
        let service = OllamaService(configuration: config)

        do {
            _ = try await service.chat(messages: [])
            XCTFail("Expected error for invalid URL")
        } catch {
            XCTAssertTrue(error is AIServiceError)
        }
    }
}
