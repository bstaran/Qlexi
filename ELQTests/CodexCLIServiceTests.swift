//
//  CodexCLIServiceTests.swift
//  ELQTests
//

import Foundation
import XCTest
@testable import ELQ

final class CodexCLIServiceTests: XCTestCase {

    // MARK: - Tests

    func testChatBuildsCodexExecArgumentsWithoutModel() async throws {
        let runner = MockCodexCommandRunner(result: .success("번역 결과"))
        let service = makeService(model: nil, runner: runner)

        let result = try await service.chat(messages: [Message(role: .user, content: "Translate this")])

        XCTAssertEqual(result, "번역 결과")
        let firstInvocation = await runner.firstInvocation()
        let invocation = try XCTUnwrap(firstInvocation)
        XCTAssertEqual(invocation.executablePath, "/usr/local/bin/codex")
        XCTAssertTrue(invocation.environment["PATH"]?.hasPrefix("/usr/local/bin:") == true)
        XCTAssertTrue(invocation.arguments.contains("exec"))
        XCTAssertTrue(invocation.arguments.contains("--ephemeral"))
        XCTAssertTrue(invocation.arguments.contains("--skip-git-repo-check"))
        XCTAssertTrue(invocation.arguments.contains("--ignore-rules"))
        XCTAssertTrue(invocation.arguments.contains("--sandbox"))
        XCTAssertTrue(invocation.arguments.contains("read-only"))
        XCTAssertTrue(invocation.arguments.contains("--ask-for-approval"))
        XCTAssertTrue(invocation.arguments.contains("never"))
        XCTAssertTrue(invocation.arguments.contains("--output-last-message"))
        XCTAssertFalse(invocation.arguments.contains("-m"))
        XCTAssertTrue(invocation.prompt.contains("Translate this"))
    }

    func testChatIncludesConfiguredModel() async throws {
        let runner = MockCodexCommandRunner(result: .success("모델 응답"))
        let service = makeService(model: "gpt-5.4-mini", runner: runner)

        _ = try await service.chat(messages: [Message(role: .user, content: "Hello")])

        let firstInvocation = await runner.firstInvocation()
        let invocation = try XCTUnwrap(firstInvocation)
        let modelFlagIndex = try XCTUnwrap(invocation.arguments.firstIndex(of: "-m"))
        XCTAssertEqual(invocation.arguments[modelFlagIndex + 1], "gpt-5.4-mini")
    }

    func testTranslateUsesTranslationPrompt() async throws {
        let runner = MockCodexCommandRunner(result: .success("안녕하세요"))
        let service = makeService(runner: runner)

        let result = try await service.translate(text: "Hello", from: "en", to: "ko")

        XCTAssertEqual(result, "안녕하세요")
        let firstInvocation = await runner.firstInvocation()
        let invocation = try XCTUnwrap(firstInvocation)
        XCTAssertTrue(invocation.prompt.contains("Hello"))
        XCTAssertTrue(invocation.prompt.contains("Korean"))
    }

    func testMissingCLIMapsToInvalidAPIKey() async throws {
        let runner = MockCodexCommandRunner(result: .failure(.executableNotFound))
        let service = makeService(runner: runner)

        do {
            _ = try await service.chat(messages: [Message(role: .user, content: "Hello")])
            XCTFail("Codex CLI 누락 에러가 발생해야 합니다.")
        } catch let error as AIServiceError {
            guard case .invalidAPIKey = error else {
                return XCTFail("invalidAPIKey가 필요하지만 \(error)가 발생했습니다.")
            }
        }
    }

    func testNonZeroExitMapsToServerError() async throws {
        let runner = MockCodexCommandRunner(result: .failure(.nonZeroExit(code: 2, stderr: "login required")))
        let service = makeService(runner: runner)

        do {
            _ = try await service.chat(messages: [Message(role: .user, content: "Hello")])
            XCTFail("비정상 종료 에러가 발생해야 합니다.")
        } catch let error as AIServiceError {
            guard case .serverError(let statusCode, let message) = error else {
                return XCTFail("serverError가 필요하지만 \(error)가 발생했습니다.")
            }
            XCTAssertEqual(statusCode, 2)
            XCTAssertEqual(message, "login required")
        }
    }

    func testCancellationMapsToCancelled() async throws {
        let runner = MockCodexCommandRunner(result: .failure(.cancelled))
        let service = makeService(runner: runner)

        do {
            _ = try await service.chat(messages: [Message(role: .user, content: "Hello")])
            XCTFail("취소 에러가 발생해야 합니다.")
        } catch let error as AIServiceError {
            guard case .cancelled = error else {
                return XCTFail("cancelled가 필요하지만 \(error)가 발생했습니다.")
            }
        }
    }

    func testStreamingYieldsSingleFinalResult() async throws {
        let runner = MockCodexCommandRunner(result: .success("최종 응답"))
        let service = makeService(runner: runner)

        let stream = try await service.chatStreaming(messages: [Message(role: .user, content: "Hello")])
        var chunks: [String] = []
        for await chunk in stream {
            chunks.append(chunk)
        }

        XCTAssertEqual(chunks, ["최종 응답"])
    }

    // MARK: - Helpers

    private func makeService(
        model: String? = nil,
        runner: MockCodexCommandRunner
    ) -> CodexCLIService {
        let configuration = AIServiceConfiguration(
            apiKey: "",
            provider: .codex,
            model: model,
            codexCLIPath: "/usr/local/bin/codex"
        )
        return CodexCLIService(configuration: configuration, runner: runner)
    }
}

// MARK: - Mock Runner

private actor MockCodexCommandRunner: CodexCommandRunning {
    struct Invocation: Sendable {
        let executablePath: String
        let arguments: [String]
        let prompt: String
        let environment: [String: String]
    }

    let result: Result<String, CodexCommandError>
    private(set) var invocations: [Invocation] = []

    init(result: Result<String, CodexCommandError>) {
        self.result = result
    }

    func run(
        executablePath: String,
        arguments: [String],
        prompt: String,
        environment: [String: String]
    ) async throws -> String {
        invocations.append(
            Invocation(
                executablePath: executablePath,
                arguments: arguments,
                prompt: prompt,
                environment: environment
            )
        )
        return try result.get()
    }

    func firstInvocation() -> Invocation? {
        invocations.first
    }
}
