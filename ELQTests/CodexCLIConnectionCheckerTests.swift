//
//  CodexCLIConnectionCheckerTests.swift
//  ELQTests
//

import XCTest
@testable import ELQ

final class CodexCLIConnectionCheckerTests: XCTestCase {

    // MARK: - Tests

    func testConnectRunsLoginStatusAndReturnsSuccessMessage() async throws {
        let runner = MockCodexLoginStatusRunner(result: .success("Logged in with ChatGPT"))
        let checker = CodexCLIConnectionChecker(runner: runner)

        let result = try await checker.connect(codexCLIPath: "/usr/local/bin/codex")

        XCTAssertEqual(result.cliPath, "/usr/local/bin/codex")
        XCTAssertEqual(result.message, "Codex 연결이 완료되었습니다.")
        let firstInvocation = await runner.firstInvocation()
        XCTAssertEqual(firstInvocation?.executablePath, "/usr/local/bin/codex")
        XCTAssertTrue(firstInvocation?.environment["PATH"]?.hasPrefix("/usr/local/bin:") == true)
    }

    func testConnectRejectsMissingCLIPath() async throws {
        let runner = MockCodexLoginStatusRunner(result: .success("Logged in"))
        let checker = CodexCLIConnectionChecker(runner: runner)

        do {
            _ = try await checker.connect(codexCLIPath: "   ")
            XCTFail("CLI 경로 누락 에러가 발생해야 합니다.")
        } catch let error as CodexCLIConnectionError {
            guard case .cliPathMissing = error else {
                return XCTFail("cliPathMissing이 필요하지만 \(error)가 발생했습니다.")
            }
            XCTAssertEqual(error.errorDescription, "Codex CLI를 찾을 수 없습니다.")
        }
    }

    func testConnectMapsLoginRequired() async throws {
        let runner = MockCodexLoginStatusRunner(result: .failure(.nonZeroExit(code: 1, stderr: "Not logged in")))
        let checker = CodexCLIConnectionChecker(runner: runner)

        do {
            _ = try await checker.connect(codexCLIPath: "/usr/local/bin/codex")
            XCTFail("로그인 필요 에러가 발생해야 합니다.")
        } catch let error as CodexCLIConnectionError {
            guard case .loginRequired(let message) = error else {
                return XCTFail("loginRequired가 필요하지만 \(error)가 발생했습니다.")
            }
            XCTAssertTrue(message.contains("codex login"))
        }
    }
}

// MARK: - Mock Runner

private actor MockCodexLoginStatusRunner: CodexLoginStatusRunning {
    struct Invocation: Sendable {
        let executablePath: String
        let environment: [String: String]
    }

    let result: Result<String, CodexLoginStatusCommandError>
    private(set) var invocations: [Invocation] = []

    init(result: Result<String, CodexLoginStatusCommandError>) {
        self.result = result
    }

    func loginStatus(executablePath: String, environment: [String: String]) async throws -> String {
        invocations.append(Invocation(executablePath: executablePath, environment: environment))
        return try result.get()
    }

    func firstInvocation() -> Invocation? {
        invocations.first
    }
}
