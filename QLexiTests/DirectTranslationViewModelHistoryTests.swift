//
//  DirectTranslationViewModelHistoryTests.swift
//  QLexiTests
//

import XCTest
@testable import QLexi

@MainActor
final class DirectTranslationViewModelHistoryTests: XCTestCase {

    // MARK: - Properties

    private var historyService: HistoryService!
    private var tempFileURL: URL!
    private var userDefaults: UserDefaults!
    private var userDefaultsSuiteName: String!

    // MARK: - Storage Keys

    private enum StorageKeys {
        static let enableStreaming = "enableStreaming"
        static let directPrimaryLanguage = "directPrimaryLanguage"
        static let directSecondaryLanguage = "directSecondaryLanguage"
    }

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()

        let tempDir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        tempFileURL = tempDir.appendingPathComponent("direct_translation_history_\(UUID().uuidString).json")
        historyService = try HistoryService(customURL: tempFileURL)
        userDefaultsSuiteName = "DirectTranslationViewModelHistoryTests.\(UUID().uuidString)"
        userDefaults = UserDefaults(suiteName: userDefaultsSuiteName)
        userDefaults.removePersistentDomain(forName: userDefaultsSuiteName)

        // 감지 결과와 무관하게 source/target을 고정하기 위해 동일 언어로 설정
        userDefaults.set("en", forKey: StorageKeys.directPrimaryLanguage)
        userDefaults.set("en", forKey: StorageKeys.directSecondaryLanguage)
    }

    override func tearDown() async throws {
        if let tempFileURL, FileManager.default.fileExists(atPath: tempFileURL.path) {
            try? FileManager.default.removeItem(at: tempFileURL)
        }

        if let userDefaultsSuiteName {
            userDefaults?.removePersistentDomain(forName: userDefaultsSuiteName)
        }

        historyService = nil
        tempFileURL = nil
        userDefaults = nil
        userDefaultsSuiteName = nil

        try await super.tearDown()
    }

    // MARK: - Tests

    func testNonStreamingTranslationSavesOneSession() async throws {
        userDefaults.set(false, forKey: StorageKeys.enableStreaming)

        let mockService = DirectTranslationHistoryTestAIService(
            translateResult: "비스트리밍 번역 결과",
            streamingChunks: []
        )
        let viewModel = makeViewModel(with: mockService)

        viewModel.translate(text: "원문 텍스트")
        await waitForTranslationToComplete(viewModel)

        let sessions = try await historyService.loadSessions()
        XCTAssertEqual(sessions.count, 1)
    }

    func testStreamingTranslationSavesOneSession() async throws {
        userDefaults.set(true, forKey: StorageKeys.enableStreaming)

        let mockService = DirectTranslationHistoryTestAIService(
            translateResult: "",
            streamingChunks: ["스트리밍 ", "번역 ", "결과"]
        )
        let viewModel = makeViewModel(with: mockService)

        viewModel.translate(text: "stream input")
        await waitForTranslationToComplete(viewModel)

        let sessions = try await historyService.loadSessions()
        XCTAssertEqual(sessions.count, 1)
        XCTAssertEqual(sessions[0].messages.last?.content, "스트리밍 번역 결과")
    }

    func testStreamingCancellationDoesNotSaveHistory() async throws {
        userDefaults.set(true, forKey: StorageKeys.enableStreaming)

        let mockService = DirectTranslationHistoryTestAIService(
            translateResult: "",
            streamingChunks: ["a", "b", "c"],
            streamingChunkDelayNanoseconds: 300_000_000
        )
        let viewModel = makeViewModel(with: mockService)

        viewModel.translate(text: "cancel me")
        try? await Task.sleep(nanoseconds: 80_000_000)
        viewModel.cancelRequest()
        await waitForTranslationToComplete(viewModel)

        // 비동기 스트림 생산 지연을 충분히 기다린 뒤 저장 여부 확인
        try? await Task.sleep(nanoseconds: 1_000_000_000)

        let sessions = try await historyService.loadSessions()
        XCTAssertTrue(sessions.isEmpty)
    }

    func testRepeatedSameInputCreatesTwoSessions() async throws {
        userDefaults.set(false, forKey: StorageKeys.enableStreaming)

        let mockService = DirectTranslationHistoryTestAIService(
            translateResult: "같은 결과",
            streamingChunks: []
        )
        let viewModel = makeViewModel(with: mockService)

        viewModel.translate(text: "same input")
        await waitForTranslationToComplete(viewModel)

        viewModel.translate(text: "same input")
        await waitForTranslationToComplete(viewModel)

        let sessions = try await historyService.loadSessions()
        XCTAssertEqual(sessions.count, 2)
    }

    func testSavedSessionHasExpectedMessageStructureAndLanguages() async throws {
        userDefaults.set(false, forKey: StorageKeys.enableStreaming)

        let mockService = DirectTranslationHistoryTestAIService(
            translateResult: "stored output",
            streamingChunks: []
        )
        let viewModel = makeViewModel(with: mockService)

        viewModel.translate(text: "stored input")
        await waitForTranslationToComplete(viewModel)

        let sessions = try await historyService.loadSessions()
        XCTAssertEqual(sessions.count, 1)

        let session = try XCTUnwrap(sessions.first)
        XCTAssertEqual(session.messages.count, 2)
        XCTAssertEqual(session.messages[0].role, .user)
        XCTAssertEqual(session.messages[0].content, "stored input")
        XCTAssertEqual(session.messages[1].role, .assistant)
        XCTAssertEqual(session.messages[1].content, "stored output")
        XCTAssertEqual(session.sourceLanguage, "auto")
        XCTAssertEqual(session.targetLanguage, "en")
        XCTAssertFalse(session.isFavorite)
    }

    func testCompletedSessionMatchesPersistedHistorySession() async throws {
        userDefaults.set(false, forKey: StorageKeys.enableStreaming)
        let mockService = DirectTranslationHistoryTestAIService(
            translateResult: "handoff output",
            streamingChunks: []
        )
        let viewModel = makeViewModel(with: mockService)

        viewModel.translate(text: "handoff input")
        await waitForTranslationToComplete(viewModel)

        let completedSession: TranslationSession = try XCTUnwrap(viewModel.completedSession)
        let savedSessions = try await historyService.loadSessions()
        let savedSession = try XCTUnwrap(savedSessions.first)
        XCTAssertEqual(completedSession.id, savedSession.id)
        XCTAssertEqual(completedSession.messages.map(\.content), ["handoff input", "handoff output"])
    }

    // MARK: - Helpers

    private func makeViewModel(with aiService: any AIService) -> DirectTranslationViewModel {
        DirectTranslationViewModel(
            historyService: historyService,
            userDefaults: userDefaults,
            aiServiceFactory: { aiService }
        )
    }

    private func waitForTranslationToComplete(_ viewModel: DirectTranslationViewModel, timeout: TimeInterval = 3.0) async {
        let deadline = Date().addingTimeInterval(timeout)

        while (viewModel.isLoading || viewModel.isStreaming) && Date() < deadline {
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
    }

}

// MARK: - Test AI Service

private actor DirectTranslationHistoryTestAIService: AIService {
    var provider: AIProvider = .claude

    private let translateResult: String
    private let streamingChunks: [String]
    private let streamingChunkDelayNanoseconds: UInt64

    init(
        translateResult: String,
        streamingChunks: [String],
        streamingChunkDelayNanoseconds: UInt64 = 0
    ) {
        self.translateResult = translateResult
        self.streamingChunks = streamingChunks
        self.streamingChunkDelayNanoseconds = streamingChunkDelayNanoseconds
    }

    func translate(text: String, from sourceLanguage: String, to targetLanguage: String) async throws -> String {
        return translateResult
    }

    func explain(text: String) async throws -> String {
        return "explain"
    }

    func chat(messages: [Message]) async throws -> String {
        return "chat"
    }

    func translateStreaming(
        text: String,
        from sourceLanguage: String,
        to targetLanguage: String
    ) async throws -> AsyncStream<String> {
        let chunks = streamingChunks
        let delay = streamingChunkDelayNanoseconds

        return AsyncStream { continuation in
            Task {
                for chunk in chunks {
                    if delay > 0 {
                        try? await Task.sleep(nanoseconds: delay)
                    }

                    guard !Task.isCancelled else { break }
                    continuation.yield(chunk)
                }
                continuation.finish()
            }
        }
    }

    func chatStreaming(messages: [Message]) async throws -> AsyncStream<String> {
        return AsyncStream { continuation in
            continuation.finish()
        }
    }

    func explainStreaming(text: String) async throws -> AsyncStream<String> {
        return AsyncStream { continuation in
            continuation.finish()
        }
    }
}
