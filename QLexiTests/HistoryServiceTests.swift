//
//  HistoryServiceTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

final class HistoryServiceTests: XCTestCase {

    // MARK: - Properties

    private var service: HistoryService!
    private var tempFileURL: URL!

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        let tempDir = FileManager.default.temporaryDirectory
        tempFileURL = tempDir.appendingPathComponent("test_history_\(UUID().uuidString).json")
        service = try HistoryService(customURL: tempFileURL)
    }

    override func tearDown() async throws {
        if FileManager.default.fileExists(atPath: tempFileURL.path) {
            try? FileManager.default.removeItem(at: tempFileURL)
        }
        service = nil
        tempFileURL = nil
        try await super.tearDown()
    }

    // MARK: - Helper

    private func makeSession(
        sourceLanguage: String = "en",
        targetLanguage: String = "ko",
        messages: [Message] = [],
        createdAt: Date = Date()
    ) -> TranslationSession {
        TranslationSession(
            createdAt: createdAt,
            messages: messages,
            sourceLanguage: sourceLanguage,
            targetLanguage: targetLanguage
        )
    }

    private func makeMessage(role: MessageRole = .user, content: String = "Hello") -> Message {
        Message(role: role, content: content)
    }

    // MARK: - Load Tests

    func testLoadSessionsEmpty() async throws {
        let sessions = try await service.loadSessions()
        XCTAssertTrue(sessions.isEmpty)
    }

    func testLoadSessionsFromEmptyFile() async throws {
        // 빈 파일 생성
        FileManager.default.createFile(atPath: tempFileURL.path, contents: Data(), attributes: nil)

        let sessions = try await service.loadSessions()
        XCTAssertTrue(sessions.isEmpty)
    }

    // MARK: - Add Tests

    func testAddSession() async throws {
        let session = makeSession(messages: [makeMessage()])
        try await service.addSession(session)

        let loaded = try await service.loadSessions()
        XCTAssertEqual(loaded.count, 1)
        XCTAssertEqual(loaded.first?.id, session.id)
        XCTAssertEqual(loaded.first?.sourceLanguage, "en")
        XCTAssertEqual(loaded.first?.targetLanguage, "ko")
    }

    func testAddMultipleSessions() async throws {
        let session1 = makeSession(messages: [makeMessage(content: "Hello")])
        let session2 = makeSession(messages: [makeMessage(content: "World")])

        try await service.addSession(session1)
        try await service.addSession(session2)

        let loaded = try await service.loadSessions()
        XCTAssertEqual(loaded.count, 2)
    }

    // MARK: - Delete Tests

    func testDeleteSession() async throws {
        let session = makeSession(messages: [makeMessage()])
        try await service.addSession(session)

        try await service.deleteSession(id: session.id)

        let loaded = try await service.loadSessions()
        XCTAssertTrue(loaded.isEmpty)
    }

    func testDeleteSessionNotFound() async throws {
        let randomID = UUID()

        do {
            try await service.deleteSession(id: randomID)
            XCTFail("Expected sessionNotFound error")
        } catch let error as HistoryService.HistoryError {
            switch error {
            case .sessionNotFound(let id):
                XCTAssertEqual(id, randomID)
            default:
                XCTFail("Expected sessionNotFound, got \(error)")
            }
        }
    }

    // MARK: - Update Tests

    func testUpdateSession() async throws {
        var session = makeSession(messages: [makeMessage(content: "Original")])
        try await service.addSession(session)

        session.messages.append(makeMessage(role: .assistant, content: "Translated"))
        try await service.updateSession(session)

        let loaded = try await service.loadSessions()
        XCTAssertEqual(loaded.first?.messages.count, 2)
        XCTAssertEqual(loaded.first?.messages.last?.content, "Translated")
    }

    func testUpdateSessionNotFound() async throws {
        let session = makeSession()

        do {
            try await service.updateSession(session)
            XCTFail("Expected sessionNotFound error")
        } catch let error as HistoryService.HistoryError {
            switch error {
            case .sessionNotFound:
                break // expected
            default:
                XCTFail("Expected sessionNotFound, got \(error)")
            }
        }
    }

    // MARK: - Get Session Tests

    func testGetSessionById() async throws {
        let session = makeSession(messages: [makeMessage()])
        try await service.addSession(session)

        let found = try await service.getSession(id: session.id)
        XCTAssertNotNil(found)
        XCTAssertEqual(found?.id, session.id)
    }

    func testGetSessionByIdNotFound() async throws {
        let found = try await service.getSession(id: UUID())
        XCTAssertNil(found)
    }

    // MARK: - Clear Tests

    func testClearAllSessions() async throws {
        try await service.addSession(makeSession(messages: [makeMessage(content: "1")]))
        try await service.addSession(makeSession(messages: [makeMessage(content: "2")]))

        let beforeClear = try await service.loadSessions()
        XCTAssertEqual(beforeClear.count, 2)

        try await service.clearAllSessions()

        let afterClear = try await service.loadSessions()
        XCTAssertTrue(afterClear.isEmpty)
    }

    // MARK: - Delete Old Sessions Tests

    func testDeleteOldSessions() async throws {
        let oldDate = Calendar.current.date(byAdding: .day, value: -10, to: Date())!
        let recentDate = Date()

        let oldSession = makeSession(
            messages: [makeMessage(content: "old")],
            createdAt: oldDate
        )
        let recentSession = makeSession(
            messages: [makeMessage(content: "recent")],
            createdAt: recentDate
        )

        try await service.addSession(oldSession)
        try await service.addSession(recentSession)

        try await service.deleteOldSessions(olderThan: 7)

        let remaining = try await service.loadSessions()
        XCTAssertEqual(remaining.count, 1)
        XCTAssertEqual(remaining.first?.id, recentSession.id)
    }

    func testDeleteOldSessionsKeepsAll() async throws {
        let session = makeSession(messages: [makeMessage()])
        try await service.addSession(session)

        try await service.deleteOldSessions(olderThan: 30)

        let remaining = try await service.loadSessions()
        XCTAssertEqual(remaining.count, 1)
    }

    // MARK: - Session Count Tests

    func testGetSessionCount() async throws {
        let count0 = try await service.getSessionCount()
        XCTAssertEqual(count0, 0)

        try await service.addSession(makeSession(messages: [makeMessage(content: "1")]))
        let count1 = try await service.getSessionCount()
        XCTAssertEqual(count1, 1)

        try await service.addSession(makeSession(messages: [makeMessage(content: "2")]))
        let count2 = try await service.getSessionCount()
        XCTAssertEqual(count2, 2)
    }

    // MARK: - File URL Tests

    func testGetFileURL() async {
        let url = await service.getFileURL()
        XCTAssertEqual(url, tempFileURL)
    }

    // MARK: - Sort Order Tests

    func testSessionsSortedByCreatedAtDescending() async throws {
        let older = makeSession(
            messages: [makeMessage(content: "older")],
            createdAt: Date().addingTimeInterval(-100)
        )
        let newer = makeSession(
            messages: [makeMessage(content: "newer")],
            createdAt: Date()
        )

        try await service.addSession(older)
        try await service.addSession(newer)

        let loaded = try await service.loadSessions()
        XCTAssertEqual(loaded.first?.id, newer.id)
        XCTAssertEqual(loaded.last?.id, older.id)
    }

    // MARK: - Save/Load Round-trip Tests

    func testSaveAndLoadPreservesData() async throws {
        let messages = [
            makeMessage(role: .user, content: "Hello"),
            makeMessage(role: .assistant, content: "Translation result")
        ]
        let session = makeSession(
            sourceLanguage: "ja",
            targetLanguage: "ko",
            messages: messages
        )

        try await service.addSession(session)
        let loaded = try await service.loadSessions()

        XCTAssertEqual(loaded.count, 1)
        let loadedSession = loaded.first!
        XCTAssertEqual(loadedSession.id, session.id)
        XCTAssertEqual(loadedSession.sourceLanguage, "ja")
        XCTAssertEqual(loadedSession.targetLanguage, "ko")
        XCTAssertEqual(loadedSession.messages.count, 2)
        XCTAssertEqual(loadedSession.messages[0].role, .user)
        XCTAssertEqual(loadedSession.messages[0].content, "Hello")
        XCTAssertEqual(loadedSession.messages[1].role, .assistant)
        XCTAssertEqual(loadedSession.messages[1].content, "Translation result")
    }

    func testSavedFileHasSecurePOSIXPermissions() async throws {
        let session = makeSession(messages: [makeMessage(content: "secure")])
        try await service.addSession(session)

        let fileURL = await service.getFileURL()
        let attributes = try FileManager.default.attributesOfItem(atPath: fileURL.path)
        let permissions = attributes[.posixPermissions] as? NSNumber

        XCTAssertEqual(permissions?.intValue, 0o600)
    }
}
