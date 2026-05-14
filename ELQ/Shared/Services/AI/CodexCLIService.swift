//
//  CodexCLIService.swift
//  ELQ
//

import Foundation

// MARK: - Codex Command Running

enum CodexCommandError: Error, Sendable {
    case executableNotFound
    case nonZeroExit(code: Int32, stderr: String)
    case cancelled
    case outputMissing
}

protocol CodexCommandRunning: Actor {
    func run(
        executablePath: String,
        arguments: [String],
        prompt: String,
        environment: [String: String]
    ) async throws -> String
}

// MARK: - Codex CLI Service

actor CodexCLIService: AIService {
    let provider: AIProvider = .codex

    private let configuration: AIServiceConfiguration
    private let runner: any CodexCommandRunning

    init(
        configuration: AIServiceConfiguration,
        runner: any CodexCommandRunning = CodexProcessRunner()
    ) {
        self.configuration = configuration
        self.runner = runner
    }

    // MARK: - Non-Streaming Methods

    func translate(text: String, from sourceLanguage: String, to targetLanguage: String) async throws -> String {
        let prompt = translationPrompt(sourceLanguage: sourceLanguage, targetLanguage: targetLanguage, text: text)
        return try await chat(messages: [Message(role: .user, content: prompt)])
    }

    func explain(text: String) async throws -> String {
        let systemPrompt = """
        You are a language teacher. Explain the meaning, grammar, and usage of the given text in detail.
        Respond in Korean.
        """
        return try await chat(
            messages: [
                Message(role: .system, content: systemPrompt),
                Message(role: .user, content: text)
            ]
        )
    }

    func chat(messages: [Message]) async throws -> String {
        let prompt = promptText(from: messages)
        return try await runCodex(prompt: prompt)
    }

    // MARK: - Streaming Methods

    func translateStreaming(
        text: String,
        from sourceLanguage: String,
        to targetLanguage: String
    ) async throws -> AsyncStream<String> {
        let result = try await translate(text: text, from: sourceLanguage, to: targetLanguage)
        return oneShotStream(result)
    }

    func chatStreaming(messages: [Message]) async throws -> AsyncStream<String> {
        let result = try await chat(messages: messages)
        return oneShotStream(result)
    }

    func explainStreaming(text: String) async throws -> AsyncStream<String> {
        let result = try await explain(text: text)
        return oneShotStream(result)
    }

    // MARK: - Private Methods

    private func runCodex(prompt: String) async throws -> String {
        let executablePath = configuration.codexCLIPath?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard executablePath.isEmpty == false else {
            throw AIServiceError.invalidAPIKey
        }

        do {
            return try await runner.run(
                executablePath: executablePath,
                arguments: commandArguments(),
                prompt: prompt,
                environment: CodexCLIEnvironment.processEnvironment(executablePath: executablePath)
            )
        } catch let error as CodexCommandError {
            throw mapCodexError(error)
        } catch {
            throw AIServiceError.networkError(error)
        }
    }

    private func commandArguments() -> [String] {
        let outputPath = FileManager.default.temporaryDirectory
            .appendingPathComponent("elq-codex-\(UUID().uuidString).txt")
            .path

        var arguments = [
            "exec",
            "--ephemeral",
            "--skip-git-repo-check",
            "--ignore-rules",
            "--sandbox",
            "read-only",
            "--ask-for-approval",
            "never",
            "--output-last-message",
            outputPath
        ]

        if let model = configuration.model?.trimmingCharacters(in: .whitespacesAndNewlines),
           model.isEmpty == false {
            arguments.append(contentsOf: ["-m", model])
        }

        arguments.append("-")
        return arguments
    }

    private func promptText(from messages: [Message]) -> String {
        messages.map { message in
            "\(message.role.rawValue): \(message.content)"
        }
        .joined(separator: "\n\n")
    }

    private func oneShotStream(_ result: String) -> AsyncStream<String> {
        AsyncStream { continuation in
            continuation.yield(result)
            continuation.finish()
        }
    }

    private func mapCodexError(_ error: CodexCommandError) -> AIServiceError {
        switch error {
        case .executableNotFound:
            return .invalidAPIKey
        case .nonZeroExit(let code, let stderr):
            return .serverError(statusCode: Int(code), message: stderr.isEmpty ? nil : stderr)
        case .cancelled:
            return .cancelled
        case .outputMissing:
            return .invalidResponse
        }
    }
}

// MARK: - Process Runner

actor CodexProcessRunner: CodexCommandRunning {
    func run(
        executablePath: String,
        arguments: [String],
        prompt: String,
        environment: [String: String]
    ) async throws -> String {
        let outputURL = try outputURL(from: arguments)
        defer {
            try? FileManager.default.removeItem(at: outputURL)
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments
        process.environment = environment

        let stdinPipe = Pipe()
        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardInput = stdinPipe
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        return try await withTaskCancellationHandler {
            try await runAndWaitForProcess(
                process,
                outputURL: outputURL,
                prompt: prompt,
                stdinPipe: stdinPipe,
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
        outputURL: URL,
        prompt: String,
        stdinPipe: Pipe,
        stdoutPipe: Pipe,
        stderrPipe: Pipe
    ) async throws -> String {
        try await withCheckedThrowingContinuation { continuation in
            process.terminationHandler = { process in
                _ = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
                let stderrData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                let stderr = String(data: stderrData, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

                if process.terminationStatus == SIGTERM {
                    continuation.resume(throwing: CodexCommandError.cancelled)
                    return
                }

                guard process.terminationStatus == 0 else {
                    continuation.resume(
                        throwing: CodexCommandError.nonZeroExit(
                            code: process.terminationStatus,
                            stderr: stderr
                        )
                    )
                    return
                }

                do {
                    let output = try String(contentsOf: outputURL, encoding: .utf8)
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    continuation.resume(returning: output)
                } catch {
                    continuation.resume(throwing: CodexCommandError.outputMissing)
                }
            }

            do {
                try process.run()
                stdinPipe.fileHandleForWriting.write(Data(prompt.utf8))
                stdinPipe.fileHandleForWriting.closeFile()
            } catch {
                continuation.resume(throwing: CodexCommandError.executableNotFound)
            }
        }
    }

    private func outputURL(from arguments: [String]) throws -> URL {
        guard let outputFlagIndex = arguments.firstIndex(of: "--output-last-message"),
              outputFlagIndex + 1 < arguments.count else {
            throw CodexCommandError.outputMissing
        }
        return URL(fileURLWithPath: arguments[outputFlagIndex + 1])
    }
}
