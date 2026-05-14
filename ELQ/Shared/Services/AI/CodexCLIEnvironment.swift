//
//  CodexCLIEnvironment.swift
//  ELQ
//

import Foundation

enum CodexCLIEnvironment {
    static func processEnvironment(executablePath: String) -> [String: String] {
        var environment = ProcessInfo.processInfo.environment
        let executableDirectory = URL(fileURLWithPath: executablePath)
            .deletingLastPathComponent()
            .path
        let existingPath = environment["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin"
        let pathComponents = existingPath.split(separator: ":").map(String.init)

        if pathComponents.contains(executableDirectory) {
            environment["PATH"] = existingPath
        } else {
            environment["PATH"] = "\(executableDirectory):\(existingPath)"
        }

        return environment
    }
}
