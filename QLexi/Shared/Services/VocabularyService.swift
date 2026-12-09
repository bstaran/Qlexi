//
//  VocabularyService.swift
//  QLexi
//

import Foundation
import OSLog

/// 단어장 데이터를 관리하는 서비스
/// Actor 패턴을 사용하여 thread-safe한 파일 시스템 기반 JSON 저장소를 제공합니다.
actor VocabularyService {
    // MARK: - Properties

    /// 단어장 파일 저장 경로
    private let fileURL: URL

    /// JSON 인코더
    private let encoder: JSONEncoder

    /// JSON 디코더
    private let decoder: JSONDecoder

    /// FileManager 인스턴스
    private let fileManager: FileManager

    private static let logger = Logger(subsystem: "com.qlexi.app", category: "VocabularyService")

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

    enum VocabularyError: LocalizedError {
        case directoryCreationFailed
        case encodingFailed
        case decodingFailed
        case saveFailed(Error)
        case loadFailed(Error)
        case wordNotFound(UUID)

        var errorDescription: String? {
            switch self {
            case .directoryCreationFailed:
                return "단어장 디렉토리 생성에 실패했습니다."
            case .encodingFailed:
                return "데이터 인코딩에 실패했습니다."
            case .decodingFailed:
                return "데이터 디코딩에 실패했습니다."
            case .saveFailed(let error):
                return "단어장 저장에 실패했습니다: \(error.localizedDescription)"
            case .loadFailed(let error):
                return "단어장 로드에 실패했습니다: \(error.localizedDescription)"
            case .wordNotFound(let id):
                return "단어를 찾을 수 없습니다: \(id.uuidString)"
            }
        }
    }

    // MARK: - Initialization

    /// VocabularyService를 초기화합니다.
    /// - Parameter customURL: 커스텀 파일 경로 (테스트용, 기본값: nil)
    init(customURL: URL? = nil) throws {
        let fileManager = FileManager.default
        self.fileManager = fileManager

        if let customURL = customURL {
            self.fileURL = customURL
        } else {
            guard let supportDirectory = fileManager.urls(
                for: .applicationSupportDirectory,
                in: .userDomainMask
            ).first else {
                throw VocabularyError.directoryCreationFailed
            }

            let qlexiDirectory = supportDirectory.appendingPathComponent("QLexi", isDirectory: true)
            self.fileURL = qlexiDirectory.appendingPathComponent("vocabulary.json")
        }

        self.encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        self.decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        try VocabularyService.createDirectoryIfNeeded(for: fileURL, fileManager: fileManager)
    }

    private init(fallbackFileURL: URL, fileManager: FileManager) {
        self.fileManager = fileManager
        self.fileURL = fallbackFileURL
        self.encoder = JSONEncoder()
        self.decoder = JSONDecoder()

        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        decoder.dateDecodingStrategy = .iso8601

        try? VocabularyService.createDirectoryIfNeeded(for: fileURL, fileManager: fileManager)
    }

    // MARK: - Directory Management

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
                throw VocabularyError.directoryCreationFailed
            }
        }

        do {
            try fileManager.setAttributes(
                [.posixPermissions: StorageProtection.directoryPermissions],
                ofItemAtPath: directory.path
            )
        } catch {
            // 기존 디렉토리 권한 변경 실패는 저장 단계에서 재시도합니다.
        }
    }

    // MARK: - Public Methods

    /// 저장된 모든 단어를 로드합니다.
    /// - Returns: 단어 배열 (최신순 정렬)
    func loadWords() async throws -> [VocabularyWord] {
        guard fileManager.fileExists(atPath: fileURL.path) else {
            return []
        }

        do {
            let data = try Data(contentsOf: fileURL)

            if data.isEmpty {
                return []
            }

            let words = try decoder.decode([VocabularyWord].self, from: data)
            return words.sorted { $0.createdAt > $1.createdAt }
        } catch is DecodingError {
            throw VocabularyError.decodingFailed
        } catch {
            throw VocabularyError.loadFailed(error)
        }
    }

    /// 단어 배열을 파일에 저장합니다.
    /// - Parameter words: 저장할 단어 배열
    private func saveWords(_ words: [VocabularyWord]) async throws {
        do {
            let data = try encoder.encode(words)
            try data.write(to: fileURL, options: [.atomic, .completeFileProtection])
            try fileManager.setAttributes(
                StorageProtection.fileAttributes,
                ofItemAtPath: fileURL.path
            )
        } catch is EncodingError {
            throw VocabularyError.encodingFailed
        } catch {
            throw VocabularyError.saveFailed(error)
        }
    }

    /// 새 단어를 추가합니다.
    /// - Parameter word: 추가할 단어
    func addWord(_ word: VocabularyWord) async throws {
        var words = try await loadWords()
        words.append(word)
        try await saveWords(words)
    }

    /// 특정 단어를 삭제합니다.
    /// - Parameter id: 삭제할 단어의 ID
    func deleteWord(id: UUID) async throws {
        var words = try await loadWords()

        guard let index = words.firstIndex(where: { $0.id == id }) else {
            throw VocabularyError.wordNotFound(id)
        }

        words.remove(at: index)
        try await saveWords(words)
    }

    /// 단어를 업데이트합니다.
    /// - Parameter word: 업데이트할 단어
    func updateWord(_ word: VocabularyWord) async throws {
        var words = try await loadWords()

        guard let index = words.firstIndex(where: { $0.id == word.id }) else {
            throw VocabularyError.wordNotFound(word.id)
        }

        words[index] = word
        try await saveWords(words)
    }

    /// 모든 단어를 삭제합니다.
    func clearAllWords() async throws {
        try await saveWords([])
    }

    /// 파일 시스템 경로를 반환합니다 (디버깅용).
    func getFileURL() -> URL {
        return fileURL
    }
}

// MARK: - Singleton Access

extension VocabularyService {
    static let shared: VocabularyService = {
        do {
            return try VocabularyService()
        } catch {
            logger.error("VocabularyService 초기화 실패. fallback 저장소 사용: \(error.localizedDescription)")
            let fallbackURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("QLexi", isDirectory: true)
                .appendingPathComponent("vocabulary.json")
            return VocabularyService(fallbackFileURL: fallbackURL, fileManager: .default)
        }
    }()
}
