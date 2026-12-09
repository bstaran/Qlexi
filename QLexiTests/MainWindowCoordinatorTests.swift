@testable import QLexi
import XCTest

@MainActor
final class MainWindowCoordinatorTests: XCTestCase {
    func testShowSettingsPresentsModalWithoutReplacingUnderlyingTab() {
        let coordinator = MainWindowCoordinator()
        coordinator.selectTab(.history)

        coordinator.showSettings()

        XCTAssertTrue(coordinator.isSettingsPresented)
        XCTAssertEqual(coordinator.selectedTab, .history)
    }

    func testSelectSettingsTabPresentsModalAndKeepsCurrentWorkspaceTab() {
        let coordinator = MainWindowCoordinator()
        coordinator.selectTab(.vocabulary)

        coordinator.selectTab(.settings)

        XCTAssertTrue(coordinator.isSettingsPresented)
        XCTAssertEqual(coordinator.selectedTab, .vocabulary)
    }

    func testOpenTranslateSelectsTranslateDismissesSettingsAndQueuesText() {
        let coordinator = MainWindowCoordinator()
        coordinator.showSettings()

        coordinator.openTranslate(text: "  hello  ")

        XCTAssertFalse(coordinator.isSettingsPresented)
        XCTAssertEqual(coordinator.selectedTab, .translate)
        guard case let .request(text) = coordinator.consumePendingTranslationEntry() else {
            return XCTFail("번역할 원문이 인계되어야 합니다.")
        }
        XCTAssertEqual(text, "hello")
        XCTAssertNil(coordinator.consumePendingTranslationEntry())
    }

    func testOpenTranslateIgnoresBlankTextButStillSelectsTranslate() {
        let coordinator = MainWindowCoordinator()
        coordinator.showSettings()

        coordinator.openTranslate(text: "   ")

        XCTAssertFalse(coordinator.isSettingsPresented)
        XCTAssertEqual(coordinator.selectedTab, .translate)
        XCTAssertNil(coordinator.consumePendingTranslationEntry())
    }

    func testOpenCompletedSessionQueuesResultWithoutCreatingTranslationRequest() {
        let coordinator = MainWindowCoordinator()
        let session = TranslationSession(
            messages: [
                Message(role: .user, content: "hello"),
                Message(role: .assistant, content: "안녕하세요")
            ],
            sourceLanguage: "en",
            targetLanguage: "ko"
        )

        coordinator.openCompletedSession(session)

        XCTAssertEqual(coordinator.selectedTab, .translate)
        guard case let .completed(queuedSession) = coordinator.consumePendingTranslationEntry() else {
            return XCTFail("완료된 Translation Session이 인계되어야 합니다.")
        }
        XCTAssertEqual(queuedSession.id, session.id)
        XCTAssertEqual(queuedSession.messages.map(\.content), ["hello", "안녕하세요"])
        XCTAssertNil(coordinator.consumePendingTranslationEntry())
    }

    func testWorkspaceLoadsCompletedSessionWithoutCallingAIProvider() async {
        let service = MockAIService()
        let chatViewModel = ChatViewModel(testService: service)
        let workspace = TranslationSessionWorkspace(viewModel: chatViewModel)
        let coordinator = MainWindowCoordinator()
        let session = TranslationSession(
            messages: [
                Message(role: .user, content: "hello"),
                Message(role: .assistant, content: "안녕하세요")
            ],
            sourceLanguage: "en",
            targetLanguage: "ko"
        )
        coordinator.openCompletedSession(session)

        let consumed = workspace.consumePendingTranslate(from: coordinator)

        XCTAssertTrue(consumed)
        XCTAssertEqual(workspace.inputText, "hello")
        XCTAssertEqual(workspace.viewModel.lastTranslationText, "안녕하세요")
        XCTAssertEqual(workspace.viewModel.currentSession?.id, session.id)
        let translateCallCount = await service.translateCallCount
        let translateStreamingCallCount = await service.translateStreamingCallCount
        XCTAssertEqual(translateCallCount, 0)
        XCTAssertEqual(translateStreamingCallCount, 0)
    }

    func testSelectTabUpdatesSelection() {
        let coordinator = MainWindowCoordinator()

        coordinator.selectTab(.vocabulary)

        XCTAssertEqual(coordinator.selectedTab, .vocabulary)
    }

    func testToggleSidebarCyclesPresentation() {
        let coordinator = MainWindowCoordinator()
        XCTAssertEqual(coordinator.sidebarPresentation, .expanded)

        coordinator.toggleSidebar()
        XCTAssertEqual(coordinator.sidebarPresentation, .iconOnly)

        coordinator.toggleSidebar()
        XCTAssertEqual(coordinator.sidebarPresentation, .expanded)
    }

    func testToggleSidebarIsIgnoredWhileSettingsModalIsPresented() {
        let coordinator = MainWindowCoordinator()
        coordinator.showSettings()

        coordinator.toggleSidebar()
        XCTAssertEqual(coordinator.sidebarPresentation, .expanded)

        coordinator.exitSettings()
        coordinator.toggleSidebar()
        XCTAssertEqual(coordinator.sidebarPresentation, .iconOnly)
    }

    func testDefaultSettingsCategoryIsGeneral() {
        let coordinator = MainWindowCoordinator()
        XCTAssertEqual(coordinator.selectedSettingsCategory, .general)
    }

    func testExitSettingsDismissesModalAndPreservesTabAndCategory() {
        let coordinator = MainWindowCoordinator()
        coordinator.selectTab(.history)
        coordinator.showSettings()
        coordinator.selectedSettingsCategory = .api

        coordinator.exitSettings()

        XCTAssertFalse(coordinator.isSettingsPresented)
        XCTAssertEqual(coordinator.selectedTab, .history)
        XCTAssertEqual(coordinator.selectedSettingsCategory, .api)
    }
}
