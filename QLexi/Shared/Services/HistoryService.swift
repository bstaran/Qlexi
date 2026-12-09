//
//  HistoryService.swift
//  QLexi
//
//  Created on 2026-01-21.
//

import Foundation
import OSLog

/// 번역 세션 히스토리를 관리하는 서비스
/// Actor 패턴을 사용하여 thread-safe한 파일 시스템 기반 JSON 저장소를 제공합니다.
actor HistoryService {
    // MARK: - Properties

    /// 히스토리 파일 저장 경로
    private let fileURL: URL

    /// JSON 인코더
    private let encoder: JSONEncoder

    /// JSON 디코더
    private let decoder: JSONDecoder

    /// FileManager 인스턴스
    private let fileManager: FileManager

    private static let logger = Logger(subsystem: "com.qlexi.app", category: "HistoryService")

    private enum StorageProtection {
        static let directoryPermissions: NSNumber = 0o700
        static let filePermissions: NSNumber = 0o600

        static var fileAttributes: [FileAttributeKey: Any] {
            [
                .posixPermissions: filePermissions,
                .protectionKey: FileProtectionType.completeUnlessOpen
            ]
        }
    }

    // MARK: - Errors

    enum HistoryError: LocalizedError {
        case directoryCreationFailed
        case fileNotFound
        case encodingFailed
        case decodingFailed
        case saveFailed(Error)
        case loadFailed(Error)
        case sessionNotFound(UUID)

        var errorDescription: String? {
            switch self {
            case .directoryCreationFailed:
                return "히스토리 디렉토리 생성에 실패했습니다."
            case .fileNotFound:
                return "히스토리 파일을 찾을 수 없습니다."
            case .encodingFailed:
                return "데이터 인코딩에 실패했습니다."
            case .decodingFailed:
                return "데이터 디코딩에 실패했습니다."
            case .saveFailed(let error):
                return "히스토리 저장에 실패했습니다: \(error.localizedDescription)"
            case .loadFailed(let error):
                return "히스토리 로드에 실패했습니다: \(error.localizedDescription)"
            case .sessionNotFound(let id):
                return "세션을 찾을 수 없습니다: \(id.uuidString)"
            }
        }
    }

    // MARK: - Initialization

    /// HistoryService를 초기화합니다.
    /// - Parameter customURL: 커스텀 파일 경로 (테스트용, 기본값: nil)
    init(customURL: URL? = nil) throws {
        let fileManager = FileManager.default
        self.fileManager = fileManager

        // 파일 경로 설정
        if let customURL = customURL {
            self.fileURL = customURL
        } else {
            // ~/Library/Application Support/QLexi/history.json
            guard let supportDirectory = fileManager.urls(
                for: .applicationSupportDirectory,
                in: .userDomainMask
            ).first else {
                throw HistoryError.directoryCreationFailed
            }

            let qlexiDirectory = supportDirectory.appendingPathComponent("QLexi", isDirectory: true)
            self.fileURL = qlexiDirectory.appendingPathComponent("history.json")
        }

        // JSON 인코더 설정
        self.encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        // JSON 디코더 설정
        self.decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        // 디렉토리 생성
        try HistoryService.createDirectoryIfNeeded(for: fileURL, fileManager: fileManager)
    }

    private init(fallbackFileURL: URL, fileManager: FileManager) {
        self.fileManager = fileManager
        self.fileURL = fallbackFileURL
        self.encoder = JSONEncoder()
        self.decoder = JSONDecoder()

        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601

        try? HistoryService.createDirectoryIfNeeded(for: fileURL, fileManager: fileManager)
    }

    // MARK: - Directory Management

    /// 필요한 경우 디렉토리를 생성합니다.
    private static func createDirectoryIfNeeded(for fileURL: URL, fileManager: FileManager) throws {
        let directory = fileURL.deletingLastPathComponent()

        if !fileManager.fileExists(atPath: directory.path) {
            do {
                try fileManager.createDirectory(
                    at: directory,
                    withIntermediateDirectories: true,
                    attributes: [.posixPermissions: StorageProtection.directoryPermissions]
                )
            } catch {
                throw HistoryError.directoryCreationFailed
            }
        }

        do {
            try fileManager.setAttributes(
                [.posixPermissions: StorageProtection.directoryPermissions],
                ofItemAtPath: directory.path
            )
        } catch {
            // 기존 디렉토리 권한 변경 실패는 치명적이지 않으므로 저장 단계에서 다시 시도합니다.
        }
    }

    // MARK: - Public Methods

    /// 저장된 모든 세션을 로드합니다.
    /// - Returns: 번역 세션 배열
    /// - Throws: HistoryError.loadFailed, HistoryError.decodingFailed
    func loadSessions() async throws -> [TranslationSession] {
        // 파일이 존재하지 않으면 빈 배열 반환
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return []
        }

        do {
            let data = try Data(contentsOf: fileURL)

            // 빈 파일인 경우 빈 배열 반환
            if data.isEmpty {
                return []
            }

            let sessions = try decoder.decode([TranslationSession].self, from: data)
            return sessions.sorted { $0.createdAt > $1.createdAt } // 최신순 정렬
        } catch is DecodingError {
            throw HistoryError.decodingFailed
        } catch {
            throw HistoryError.loadFailed(error)
        }
    }

    /// 세션 배열을 파일에 저장합니다.
    /// - Parameter sessions: 저장할 세션 배열
    /// - Throws: HistoryError.saveFailed, HistoryError.encodingFailed
    func saveSessions(_ sessions: [TranslationSession]) async throws {
        do {
            let data = try encoder.encode(sessions)
            try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
            try fileManager.setAttributes(
                StorageProtection.fileAttributes,
                ofItemAtPath: fileURL.path
            )
        } catch is EncodingError {
            throw HistoryError.encodingFailed
        } catch {
            throw HistoryError.saveFailed(error)
        }
    }

    /// 새 세션을 추가합니다.
    /// - Parameter session: 추가할 세션
    /// - Throws: HistoryError
    func addSession(_ session: TranslationSession) async throws {
        var sessions = try await loadSessions()
        sessions.append(session)
        try await saveSessions(sessions)
    }

    /// 특정 세션을 삭제합니다.
    /// - Parameter id: 삭제할 세션의 ID
    /// - Throws: HistoryError.sessionNotFound, HistoryError
    func deleteSession(id: UUID) async throws {
        var sessions = try await loadSessions()

        guard let index = sessions.firstIndex(where: { $0.id == id }) else {
            throw HistoryError.sessionNotFound(id)
        }

        sessions.remove(at: index)
        try await saveSessions(sessions)
    }

    /// 특정 세션을 업데이트합니다.
    /// - Parameter session: 업데이트할 세션
    /// - Throws: HistoryError.sessionNotFound, HistoryError
    func updateSession(_ session: TranslationSession) async throws {
        var sessions = try await loadSessions()

        guard let index = sessions.firstIndex(where: { $0.id == session.id }) else {
            throw HistoryError.sessionNotFound(session.id)
        }

        sessions[index] = session
        try await saveSessions(sessions)
    }

    /// 특정 세션을 ID로 조회합니다.
    /// - Parameter id: 조회할 세션의 ID
    /// - Returns: 찾은 세션, 없으면 nil
    /// - Throws: HistoryError.loadFailed
    func getSession(id: UUID) async throws -> TranslationSession? {
        let sessions = try await loadSessions()
        return sessions.first { $0.id == id }
    }

    /// 모든 세션을 삭제합니다.
    /// - Throws: HistoryError.saveFailed
    func clearAllSessions() async throws {
        try await saveSessions([])
    }

    /// 특정 기간보다 오래된 세션을 삭제합니다.
    /// - Parameter days: 삭제할 기준 일수
    /// - Throws: HistoryError
    func deleteOldSessions(olderThan days: Int) async throws {
        let sessions = try await loadSessions()
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()

        let filteredSessions = sessions.filter { $0.createdAt >= cutoffDate }
        try await saveSessions(filteredSessions)
    }

    /// 세션 개수를 반환합니다.
    /// - Returns: 저장된 세션의 개수
    /// - Throws: HistoryError.loadFailed
    func getSessionCount() async throws -> Int {
        let sessions = try await loadSessions()
        return sessions.count
    }

    /// 파일 시스템 경로를 반환합니다 (디버깅용).
    /// - Returns: 히스토리 파일 경로
    func getFileURL() -> URL {
        return fileURL
    }
}

// MARK: - Singleton Access (Optional)

extension HistoryService {
    /// 싱글톤 인스턴스 (선택적)
    /// 앱 전체에서 하나의 인스턴스를 공유하려는 경우 사용
    static let shared: HistoryService = {
        do {
            return try HistoryService()
        } catch {
            logger.error("HistoryService 초기화 실패. fallback 저장소 사용: \(error.localizedDescription)")
            let fallbackURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("QLexi", isDirectory: true)
                .appendingPathComponent("history.json")
            return HistoryService(fallbackFileURL: fallbackURL, fileManager: .default)
        }
    }()
}
