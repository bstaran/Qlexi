//
//  CodexCLIConnectionChecker.swift
//  ELQ
//

import Foundation

// MARK: - Codex CLI Connection

struct CodexCLIConnectionResult: Equatable, Sendable {
    let cliPath: String
    let message: String
}

enum CodexCLIConnectionError: LocalizedError, Sendable {
    case cliPathMissing
    case cliUnavailable(String)
    case loginRequired(String)
    case cancelled

    var errorDescription: String? {
        switch self {
        case .cliPathMissing:
            return "Codex CLI를 찾을 수 없습니다."
        case .cliUnavailable(let message):
            return message
        case .loginRequired(let message):
            return message
        case .cancelled:
            return "Codex 연결 확인이 취소되었습니다."
        }
    }
}

enum CodexLoginStatusCommandError: Error, Sendable {
    case executableNotFound
    case nonZeroExit(code: Int32, stderr: String)
    case cancelled
}

protocol CodexLoginStatusRunning: Actor {
    func loginStatus(executablePath: String, environment: [String: String]) async throws -> String
}

actor CodexCLIConnectionChecker {
    private let runner: any CodexLoginStatusRunning

    init(runner: any CodexLoginStatusRunning = CodexLoginStatusProcessRunner()) {
        self.runner = runner
    }

    func connect(codexCLIPath: String) async throws -> CodexCLIConnectionResult {
        let trimmedPath = codexCLIPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedPath.isEmpty == false else {
            throw CodexCLIConnectionError.cliPathMissing
        }

        do {
            _ = try await runner.loginStatus(
                executablePath: trimmedPath,
                environment: CodexCLIEnvironment.processEnvironment(executablePath: trimmedPath)
            )
            return CodexCLIConnectionResult(
                cliPath: trimmedPath,
                message: "Codex 연결이 완료되었습니다."
            )
        } catch let error as CodexLoginStatusCommandError {
            throw mapCommandError(error)
        } catch {
            throw CodexCLIConnectionError.cliUnavailable(error.localizedDescription)
        }
    }

    private func mapCommandError(_ error: CodexLoginStatusCommandError) -> CodexCLIConnectionError {
        switch error {
        case .executableNotFound:
            return .cliUnavailable("Codex CLI를 실행할 수 없습니다.")
        case .nonZeroExit(_, let stderr):
            let detail = stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            let suffix = detail.isEmpty ? "" : "\n\(detail)"
            let message = [
                "Codex CLI 로그인이 필요합니다.",
                "터미널에서 codex login을 실행한 뒤 다시 연결하세요."
            ].joined(separator: " ")
            return .loginRequired("\(message)\(suffix)")
        case .cancelled:
            return .cancelled
        }
    }
}

// MARK: - Process Runner

actor CodexLoginStatusProcessRunner: CodexLoginStatusRunning {
    func loginStatus(executablePath: String, environment: [String: String]) async throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = ["login", "status"]
        process.environment = environment

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        return try await withTaskCancellationHandler {
            try await runAndWaitForProcess(
                process,
                stdoutPipe: stdoutPipe,
                stderrPipe: stderrPipe
            )
        } onCancel: {
            if process.isRunning {
                process.terminate()
            }
        }
    }

    // MARK: - Private Methods

    private func runAndWaitForProcess(
        _ process: Process,
        stdoutPipe: Pipe,
        stderrPipe: Pipe
    ) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            process.terminationHandler = { process in
                let stdoutData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                let stdout = String(data: stdoutData, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                let stderr = String(data: stderrData, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

                if process.terminationStatus == SIGTERM {
                    continuation.resume(throwing: CodexLoginStatusCommandError.cancelled)
                    return
                }

                guard process.terminationStatus == 0 else {
                    continuation.resume(
                        throwing: CodexLoginStatusCommandError.nonZeroExit(
                            code: process.terminationStatus,
                            stderr: stderr
                        )
                    )
                    return
                }

                continuation.resume(returning: stdout)
            }

            do {
                try process.run()
            } catch {
                continuation.resume(throwing: CodexLoginStatusCommandError.executableNotFound)
            }
        }
    }
}
