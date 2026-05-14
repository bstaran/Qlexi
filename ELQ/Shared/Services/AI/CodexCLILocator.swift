//
//  CodexCLILocator.swift
//  ELQ
//

import Darwin
import Foundation

// MARK: - Codex CLI Location

enum CodexCLILocationResult: Equatable, Sendable {
    case found(String)
    case notFound
}

protocol CodexCLIShellPathResolving {
    func resolveCodexPath() -> String?
}

struct CodexShellCommandResult {
    let terminationStatus: Int32
    let stdout: String
}

protocol CodexShellCommandRunning {
    func run(
        executablePath: String,
        arguments: [String],
        environment: [String: String]
    ) -> CodexShellCommandResult?
}

struct CodexShellCommandProcessRunner: CodexShellCommandRunning {
    func run(
        executablePath: String,
        arguments: [String],
        environment: [String: String]
    ) -> CodexShellCommandResult? {
        let process = Process()
        let outputPipe = Pipe()

        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = arguments
        process.environment = environment
        process.standardOutput = outputPipe
        process.standardError = Pipe()

        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return nil
        }

        let outputData = outputPipe.fileHandleForReading.readDataToEndOfFile()
        let output = String(data: outputData, encoding: .utf8) ?? ""
        return CodexShellCommandResult(
            terminationStatus: process.terminationStatus,
            stdout: output
        )
    }
}

struct CodexLoginShellPathResolver: CodexCLIShellPathResolving {
    private let homeDirectoryURL: URL?
    private let runner: any CodexShellCommandRunning

    init(
        homeDirectoryURL: URL? = CodexCLILocator.realUserHomeDirectoryURL(),
        runner: any CodexShellCommandRunning = CodexShellCommandProcessRunner()
    ) {
        self.homeDirectoryURL = homeDirectoryURL
        self.runner = runner
    }

    func resolveCodexPath() -> String? {
        guard let result = runner.run(
            executablePath: "/bin/zsh",
            arguments: ["-lic", "command -v codex"],
            environment: shellEnvironment()
        ) else {
            return nil
        }

        guard result.terminationStatus == 0 else {
            return nil
        }

        return result.stdout
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { output in
                output.hasPrefix("/") && output.hasSuffix("/codex")
            }
    }

    private func shellEnvironment() -> [String: String] {
        var environment = ProcessInfo.processInfo.environment
        if let homeDirectoryURL {
            environment["HOME"] = homeDirectoryURL.path
        }
        environment["SHELL"] = "/bin/zsh"
        environment["PATH"] = environment["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"
        return environment
    }
}

struct CodexCLILocator {
    private let defaultCandidatePaths: [String]
    private let fileManager: FileManager
    private let shellPathResolver: any CodexCLIShellPathResolving
    private let userHomeDirectoryURL: URL?

    init(
        defaultCandidatePaths: [String] = Self.defaultCandidatePaths(),
        fileManager: FileManager = .default,
        shellPathResolver: any CodexCLIShellPathResolving = CodexLoginShellPathResolver(),
        userHomeDirectoryURL: URL? = Self.realUserHomeDirectoryURL()
    ) {
        self.defaultCandidatePaths = defaultCandidatePaths
        self.fileManager = fileManager
        self.shellPathResolver = shellPathResolver
        self.userHomeDirectoryURL = userHomeDirectoryURL
    }

    func locate(storedCLIPath: String?) -> CodexCLILocationResult {
        if let storedCLIPath = storedCLIPath?.trimmingCharacters(in: .whitespacesAndNewlines),
           storedCLIPath.hasPrefix("/") {
            return .found(storedCLIPath)
        }

        if let defaultPath = firstExecutablePath(in: defaultCandidatePaths) {
            return .found(defaultPath)
        }

        if let shellPath = shellPathResolver.resolveCodexPath() {
            return .found(shellPath)
        }

        guard let path = firstExecutablePath(in: userHomeCandidatePaths()) else {
            return .notFound
        }
        return .found(path)
    }

    @MainActor
    func locateAutomatically(defaults: UserDefaults = .standard) -> CodexCLILocationResult {
        let storedCLIPath = ProviderSettingsStore.storedCodexCLIPath(defaults: defaults)
        return locate(storedCLIPath: storedCLIPath)
    }

    func locate(inSearchRoot rootURL: URL) -> CodexCLILocationResult {
        guard let path = firstExecutablePath(in: candidatePaths(inSearchRoot: rootURL)) else {
            return .notFound
        }
        return .found(path)
    }

    // MARK: - Private Methods

    private func userHomeCandidatePaths() -> [String] {
        guard let userHomeDirectoryURL else {
            return []
        }
        return candidatePaths(inSearchRoot: userHomeDirectoryURL)
    }

    private func candidatePaths(inSearchRoot rootURL: URL) -> [String] {
        var paths = nvmCandidatePaths(inSearchRoot: rootURL)
        let rootCandidatePaths = [
            rootURL.appendingPathComponent(".local/bin/codex").path,
            rootURL.appendingPathComponent(".npm-global/bin/codex").path,
            rootURL.appendingPathComponent(".bun/bin/codex").path,
            rootURL.appendingPathComponent("bin/codex").path,
            rootURL.appendingPathComponent("codex").path
        ]
        paths.append(contentsOf: rootCandidatePaths)
        return deduplicated(paths)
    }

    private func nvmCandidatePaths(inSearchRoot rootURL: URL) -> [String] {
        let nvmRootURL = rootURL.lastPathComponent == ".nvm"
            ? rootURL
            : rootURL.appendingPathComponent(".nvm", isDirectory: true)
        let versionsURL = nvmRootURL
            .appendingPathComponent("versions", isDirectory: true)
            .appendingPathComponent("node", isDirectory: true)

        guard let versionURLs = try? fileManager.contentsOfDirectory(
            at: versionsURL,
            includingPropertiesForKeys: nil
        ) else {
            return []
        }

        return versionURLs
            .sorted { lhs, rhs in
                isNodeVersion(lhs.lastPathComponent, newerThan: rhs.lastPathComponent)
            }
            .map { $0.appendingPathComponent("bin/codex").path }
    }

    private func firstExecutablePath(in paths: [String]) -> String? {
        paths.first { fileManager.isExecutableFile(atPath: $0) }
    }

    private func nodeVersionSortKey(_ version: String) -> [Int] {
        version
            .trimmingCharacters(in: CharacterSet(charactersIn: "v"))
            .split(separator: ".")
            .map { component in
                Int(component.prefix { $0.isNumber }) ?? 0
            }
    }

    private func isNodeVersion(_ lhs: String, newerThan rhs: String) -> Bool {
        let lhsKey = nodeVersionSortKey(lhs)
        let rhsKey = nodeVersionSortKey(rhs)
        let count = max(lhsKey.count, rhsKey.count)

        for index in 0..<count {
            let lhsValue = index < lhsKey.count ? lhsKey[index] : 0
            let rhsValue = index < rhsKey.count ? rhsKey[index] : 0
            if lhsValue != rhsValue {
                return lhsValue > rhsValue
            }
        }

        return false
    }

    private func deduplicated(_ paths: [String]) -> [String] {
        var seen = Set<String>()
        return paths.filter { path in
            guard seen.contains(path) == false else { return false }
            seen.insert(path)
            return true
        }
    }

    private static func defaultCandidatePaths() -> [String] {
        [
            "/opt/homebrew/bin/codex",
            "/usr/local/bin/codex",
            "/usr/bin/codex"
        ]
    }

    static func realUserHomeDirectoryURL() -> URL? {
        guard let passwordEntry = getpwuid(getuid()),
              let homeDirectory = passwordEntry.pointee.pw_dir else {
            return nil
        }
        return URL(fileURLWithPath: String(cString: homeDirectory), isDirectory: true)
    }
}
