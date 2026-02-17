import XCTest
@testable import ELQ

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

    func testGroupedSessionsContainsExpectedBuckets() async throws {
        let calendar = Calendar.current
        let now = Date()
        let yesterday = calendar.date(byAdding: .day, value: -1, to: now)!

        var thisWeek = calendar.date(byAdding: .day, value: -2, to: now)!
        if calendar.isDateInToday(thisWeek) || calendar.isDateInYesterday(thisWeek) {
            thisWeek = calendar.date(byAdding: .day, value: -3, to: now)!
        }

        let older = calendar.date(byAdding: .day, value: -10, to: now)!

        try await service.addSession(makeSession(createdAt: now, text: "today"))
        try await service.addSession(makeSession(createdAt: yesterday, text: "yesterday"))
        try await service.addSession(makeSession(createdAt: thisWeek, text: "week"))
        try await service.addSession(makeSession(createdAt: older, text: "older"))

        await viewModel.loadSessions()

        let keys = Set(viewModel.groupedSessions.map { $0.key })
        XCTAssertTrue(keys.contains("Today"))
        XCTAssertTrue(keys.contains("Yesterday"))
        XCTAssertTrue(keys.contains("This Week"))
        XCTAssertTrue(keys.contains("Older"))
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
