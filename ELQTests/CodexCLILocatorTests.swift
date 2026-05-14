//
//  CodexCLILocatorTests.swift
//  ELQTests
//

import Foundation
import XCTest
@testable import ELQ

final class CodexCLILocatorTests: XCTestCase {

    // MARK: - Tests

    func testLocateFindsExecutableFromDefaultCandidates() throws {
        let codexURL = try makeExecutableCodex()
        let locator = CodexCLILocator(defaultCandidatePaths: [codexURL.path])

        let result = locator.locate(storedCLIPath: nil)

        XCTAssertEqual(result, .found(codexURL.path))
    }

    func testLocateFindsExecutableFromLoginShellPath() throws {
        let codexURL = try makeExecutableCodex()
        let locator = CodexCLILocator(
            defaultCandidatePaths: [],
            shellPathResolver: MockCodexShellPathResolver(path: codexURL.path),
            userHomeDirectoryURL: nil
        )

        let result = locator.locate(storedCLIPath: nil)

        XCTAssertEqual(result, .found(codexURL.path))
    }

    func testLocateTrustsLoginShellPathWhenFileManagerCannotStatExecutable() {
        let shellPath = "/Users/test/.nvm/versions/node/v22.22.0/bin/codex"
        let locator = CodexCLILocator(
            defaultCandidatePaths: [],
            shellPathResolver: MockCodexShellPathResolver(path: shellPath),
            userHomeDirectoryURL: nil
        )

        let result = locator.locate(storedCLIPath: nil)

        XCTAssertEqual(result, .found(shellPath))
    }

    @MainActor
    func testLoginShellResolverUsesInteractiveLoginShellWithRealHome() {
        let homeURL = makeTemporaryDirectory()
        let runner = AssertingCodexShellCommandRunner(
            expectedHomePath: homeURL.path,
            result: CodexShellCommandResult(
                terminationStatus: 0,
                stdout: "/Users/test/.nvm/versions/node/v22.22.0/bin/codex\n"
            )
        )
        let resolver = CodexLoginShellPathResolver(homeDirectoryURL: homeURL, runner: runner)

        let result = resolver.resolveCodexPath()

        XCTAssertEqual(result, "/Users/test/.nvm/versions/node/v22.22.0/bin/codex")
    }

    func testLoginShellResolverIgnoresShellStartupOutput() {
        let runner = AssertingCodexShellCommandRunner(
            expectedHomePath: "/Users/test",
            result: CodexShellCommandResult(
                terminationStatus: 0,
                stdout: "nvm initialized\n/Users/test/.nvm/versions/node/v22.22.0/bin/codex\n"
            )
        )
        let resolver = CodexLoginShellPathResolver(
            homeDirectoryURL: URL(fileURLWithPath: "/Users/test", isDirectory: true),
            runner: runner
        )

        let result = resolver.resolveCodexPath()

        XCTAssertEqual(result, "/Users/test/.nvm/versions/node/v22.22.0/bin/codex")
    }

    func testLocateFindsNVMExecutableInsideSearchRoot() throws {
        let rootURL = makeTemporaryDirectory()
        let codexURL = try makeExecutableCodex(
            under: rootURL.appendingPathComponent(".nvm/versions/node/v22.22.0/bin", isDirectory: true)
        )
        let locator = CodexCLILocator(defaultCandidatePaths: [])

        let result = locator.locate(inSearchRoot: rootURL)

        XCTAssertEqual(result, .found(codexURL.path))
    }

    func testLocatePrefersHighestNVMVersionInsideSearchRoot() throws {
        let rootURL = makeTemporaryDirectory()
        _ = try makeExecutableCodex(
            under: rootURL.appendingPathComponent(".nvm/versions/node/v20.1.0/bin", isDirectory: true)
        )
        let latestURL = try makeExecutableCodex(
            under: rootURL.appendingPathComponent(".nvm/versions/node/v22.22.0/bin", isDirectory: true)
        )
        _ = try makeExecutableCodex(
            under: rootURL.appendingPathComponent(".nvm/versions/node/v22.9.0/bin", isDirectory: true)
        )
        let locator = CodexCLILocator(defaultCandidatePaths: [])

        let result = locator.locate(inSearchRoot: rootURL)

        XCTAssertEqual(result, .found(latestURL.path))
    }

    func testLocateFindsNVMExecutableInsideUserHomeAutomatically() throws {
        let homeURL = makeTemporaryDirectory()
        let codexURL = try makeExecutableCodex(
            under: homeURL.appendingPathComponent(".nvm/versions/node/v22.22.0/bin", isDirectory: true)
        )
        let locator = CodexCLILocator(
            defaultCandidatePaths: [],
            shellPathResolver: MockCodexShellPathResolver(path: nil),
            userHomeDirectoryURL: homeURL
        )

        let result = locator.locate(storedCLIPath: nil)

        XCTAssertEqual(result, .found(codexURL.path))
    }

    func testLocateReturnsNotFoundWhenNoCandidateExists() {
        let locator = CodexCLILocator(
            defaultCandidatePaths: [],
            shellPathResolver: MockCodexShellPathResolver(path: nil),
            userHomeDirectoryURL: nil
        )

        let result = locator.locate(storedCLIPath: nil)

        XCTAssertEqual(result, .notFound)
    }

    // MARK: - Helpers

    private func makeExecutableCodex(under directoryURL: URL? = nil) throws -> URL {
        let directoryURL = directoryURL ?? makeTemporaryDirectory()
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)

        let codexURL = directoryURL.appendingPathComponent("codex")
        FileManager.default.createFile(atPath: codexURL.path, contents: Data("#!/bin/sh\n".utf8))
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o755],
            ofItemAtPath: codexURL.path
        )
        return codexURL
    }

    private func makeTemporaryDirectory() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("elq-codex-locator-\(UUID().uuidString)", isDirectory: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: url)
        }
        return url
    }
}

// MARK: - Mock Shell Path Resolver

private struct MockCodexShellPathResolver: CodexCLIShellPathResolving {
    let path: String?

    func resolveCodexPath() -> String? {
        path
    }
}

private struct AssertingCodexShellCommandRunner: CodexShellCommandRunning {
    let expectedHomePath: String
    let result: CodexShellCommandResult?

    func run(
        executablePath: String,
        arguments: [String],
        environment: [String: String]
    ) -> CodexShellCommandResult? {
        XCTAssertEqual(executablePath, "/bin/zsh")
        XCTAssertEqual(arguments, ["-lic", "command -v codex"])
        XCTAssertEqual(environment["HOME"], expectedHomePath)
        return result
    }
}
