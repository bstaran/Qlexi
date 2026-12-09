import XCTest
@testable import QLexi

@MainActor
final class HistoryViewModelTests: XCTestCase {

    private var tempFileURL: URL!
    private var service: HistoryService!
    private var viewModel: HistoryViewModel!

    override func setUp() async throws {
        try await super.setUp()
        tempFileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("history_vm_\(UUID().uuidString).json")
        service = try HistoryService(customURL: tempFileURL)
        viewModel = HistoryViewModel(historyService: service)
    }

    override func tearDown() async throws {
        if FileManager.default.fileExists(atPath: tempFileURL.path) {
            try? FileManager.default.removeItem(at: tempFileURL)
        }
        viewModel = nil
        service = nil
        tempFileURL = nil
        try await super.tearDown()
    }

    private func makeSession(createdAt: Date, text: String, favorite: Bool = false) -> TranslationSession {
        TranslationSession(
            createdAt: createdAt,
            messages: [
                Message(role: .user, content: "\(text)-user"),
                Message(role: .assistant, content: "\(text)-assistant")
            ],
            sourceLanguage: "en",
            targetLanguage: "ko",
            isFavorite: favorite
        )
    }

    func testSortedSessionsNewestFirst() async throws {
        let older = makeSession(createdAt: Date().addingTimeInterval(-200), text: "older")
        let newer = makeSession(createdAt: Date(), text: "newer")

        try await service.addSession(older)
        try await service.addSession(newer)
        await viewModel.loadSessions()

        let sorted = viewModel.sortedSessions(order: .newest)
        XCTAssertEqual(sorted.map(\.id), [newer.id, older.id])
    }

    func testSortedSessionsOldestFirst() async throws {
        let older = makeSession(createdAt: Date().addingTimeInterval(-200), text: "older")
        let newer = makeSession(createdAt: Date(), text: "newer")

        try await service.addSession(older)
        try await service.addSession(newer)
        await viewModel.loadSessions()

        let sorted = viewModel.sortedSessions(order: .oldest)
        XCTAssertEqual(sorted.map(\.id), [older.id, newer.id])
    }

    func testSortedSessionsAppliesSearchFilterBeforeSorting() async throws {
        let matchingOlder = makeSession(createdAt: Date().addingTimeInterval(-300), text: "match older")
        let excludedMiddle = makeSession(createdAt: Date().addingTimeInterval(-200), text: "ignored")
        let matchingNewer = makeSession(createdAt: Date().addingTimeInterval(-100), text: "match newer")

        try await service.addSession(matchingOlder)
        try await service.addSession(excludedMiddle)
        try await service.addSession(matchingNewer)
        await viewModel.loadSessions()

        viewModel.searchText = "match"

        let sorted = viewModel.sortedSessions(order: .oldest)
        XCTAssertEqual(sorted.map(\.id), [matchingOlder.id, matchingNewer.id])
    }

    func testToggleFavoritePersistsToService() async throws {
        let session = makeSession(createdAt: Date(), text: "favorite", favorite: false)
        try await service.addSession(session)
        await viewModel.loadSessions()

        guard let target = viewModel.sessions.first else {
            return XCTFail("세션 로드 실패")
        }

        await viewModel.toggleFavorite(id: target.id)

        guard let updated = try await service.getSession(id: target.id) else {
            return XCTFail("세션 조회 실패")
        }

        XCTAssertTrue(updated.isFavorite)
        XCTAssertTrue(viewModel.sessions.first?.isFavorite ?? false)
    }

    func testSelectSessionWithoutConnectionSetsError() {
        let session = makeSession(createdAt: Date(), text: "select")
        viewModel.selectSession(session)

        XCTAssertNotNil(viewModel.errorMessage)
        XCTAssertTrue(viewModel.errorMessage?.contains("ChatViewModel") ?? false)
    }

    func testSelectSessionLoadsMessagesIntoChatViewModel() async throws {
        let chatViewModel = ChatViewModel(testService: MockAIService())
        viewModel.connect(chatViewModel: chatViewModel)

        let session = makeSession(createdAt: Date(), text: "restore")
        viewModel.selectSession(session)

        XCTAssertEqual(chatViewModel.messages.count, 2)
        XCTAssertEqual(chatViewModel.messages.first?.content, "restore-user")
        XCTAssertEqual(chatViewModel.messages.last?.content, "restore-assistant")
    }
}
