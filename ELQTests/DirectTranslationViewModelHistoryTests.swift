//
//  DirectTranslationViewModelHistoryTests.swift
//  ELQTests
//

import XCTest
@testable import ELQ

@MainActor
final class DirectTranslationViewModelHistoryTests: XCTestCase {

    // MARK: - Properties

    private var historyService: HistoryService!
    private var tempFileURL: URL!

    private var originalEnableStreaming: Any?
    private var originalDirectPrimaryLanguage: Any?
    private var originalDirectSecondaryLanguage: Any?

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

        originalEnableStreaming = UserDefaults.standard.object(forKey: StorageKeys.enableStreaming)
        originalDirectPrimaryLanguage = UserDefaults.standard.object(forKey: StorageKeys.directPrimaryLanguage)
        originalDirectSecondaryLanguage = UserDefaults.standard.object(forKey: StorageKeys.directSecondaryLanguage)

        // 감지 결과와 무관하게 source/target을 고정하기 위해 동일 언어로 설정
        UserDefaults.standard.set("en", forKey: StorageKeys.directPrimaryLanguage)
        UserDefaults.standard.set("en", forKey: StorageKeys.directSecondaryLanguage)
    }

    override func tearDown() async throws {
        restoreUserDefault(StorageKeys.enableStreaming, originalValue: originalEnableStreaming)
        restoreUserDefault(StorageKeys.directPrimaryLanguage, originalValue: originalDirectPrimaryLanguage)
        restoreUserDefault(StorageKeys.directSecondaryLanguage, originalValue: originalDirectSecondaryLanguage)

        if let tempFileURL, FileManager.default.fileExists(atPath: tempFileURL.path) {
            try? FileManager.default.removeItem(at: tempFileURL)
        }

        historyService = nil
        tempFileURL = nil

        try await super.tearDown()
    }

    // MARK: - Tests

    func testNonStreamingTranslationSavesOneSession() async throws {
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)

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
        UserDefaults.standard.set(true, forKey: StorageKeys.enableStreaming)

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
        UserDefaults.standard.set(true, forKey: StorageKeys.enableStreaming)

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
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)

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
        UserDefaults.standard.set(false, forKey: StorageKeys.enableStreaming)

        let mockService = DirectTranslationHistoryTestAIService(
            translateResult: "stored output",
            streamingChunks: []
        )
        let viewModel = makeViewModel(with: mockService)

        viewModel.translate(text: "stored input")
        await waitForTranslationToComplete(viewModel)

        let sessions = try await historyService.loadSessions()
        XCTAssertEqual(sessions.count, 1)

        let session = sessions[0]
        XCTAssertEqual(session.messages.count, 2)
        XCTAssertEqual(session.messages[0].role, .user)
        XCTAssertEqual(session.messages[0].content, "stored input")
        XCTAssertEqual(session.messages[1].role, .assistant)
        XCTAssertEqual(session.messages[1].content, "stored output")
        XCTAssertEqual(session.sourceLanguage, "auto")
        XCTAssertEqual(session.targetLanguage, "en")
        XCTAssertFalse(session.isFavorite)
    }

    // MARK: - Helpers

    private func makeViewModel(with aiService: any AIService) -> DirectTranslationViewModel {
        DirectTranslationViewModel(
            historyService: historyService,
            aiServiceFactory: { aiService }
        )
    }

    private func waitForTranslationToComplete(_ viewModel: DirectTranslationViewModel, timeout: TimeInterval = 3.0) async {
        let deadline = Date().addingTimeInterval(timeout)

        while (viewModel.isLoading || viewModel.isStreaming) && Date() < deadline {
            try? await Task.sleep(nanoseconds: 20_000_000)
        }
    }

    private func restoreUserDefault(_ key: String, originalValue: Any?) {
        if let originalValue {
            UserDefaults.standard.set(originalValue, forKey: key)
        } else {
            UserDefaults.standard.removeObject(forKey: key)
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
