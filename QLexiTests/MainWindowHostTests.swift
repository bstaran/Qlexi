@testable import QLexi
import XCTest

@MainActor
final class MainWindowHostTests: XCTestCase {
    func testShowSettingsPresentsModalAndDisablesWindowMovement() {
        let coordinator = MainWindowCoordinator()
        var created = false
        let host = MainWindowHost(
            coordinator: coordinator,
            makeWindow: {
                created = true
                return NSWindow(
                    contentRect: NSRect(x: 0, y: 0, width: 200, height: 200),
                    styleMask: [.titled, .closable],
                    backing: .buffered,
                    defer: false
                )
            },
            presentAsRegularApp: {}
        )

        host.showSettings()

        XCTAssertTrue(created)
        XCTAssertNotNil(host.window)
        XCTAssertTrue(coordinator.isSettingsPresented)
        XCTAssertEqual(host.window?.isMovable, false)
        XCTAssertEqual(host.window?.isMovableByWindowBackground, false)
    }

    func testDismissSettingsRestoresWindowMovement() {
        let coordinator = MainWindowCoordinator()
        let host = MainWindowHost(
            coordinator: coordinator,
            makeWindow: {
                NSWindow(
                    contentRect: NSRect(x: 0, y: 0, width: 200, height: 200),
                    styleMask: [.titled, .closable],
                    backing: .buffered,
                    defer: false
                )
            },
            presentAsRegularApp: {}
        )

        host.showSettings()
        XCTAssertEqual(host.window?.isMovable, false)

        host.dismissSettings()
        XCTAssertFalse(coordinator.isSettingsPresented)
        XCTAssertEqual(host.window?.isMovable, true)
        XCTAssertEqual(host.window?.isMovableByWindowBackground, false)
    }

    func testOpenTranslateDismissesSettingsAndRestoresWindowMovement() {
        let coordinator = MainWindowCoordinator()
        let host = MainWindowHost(
            coordinator: coordinator,
            makeWindow: {
                NSWindow(
                    contentRect: NSRect(x: 0, y: 0, width: 200, height: 200),
                    styleMask: [.titled, .closable],
                    backing: .buffered,
                    defer: false
                )
            },
            presentAsRegularApp: {}
        )

        host.showSettings()
        host.openTranslate(text: "bonjour")

        XCTAssertFalse(coordinator.isSettingsPresented)
        XCTAssertEqual(host.window?.isMovable, true)
        XCTAssertEqual(coordinator.selectedTab, .translate)
        guard case let .request(text) = coordinator.consumePendingTranslationEntry() else {
            return XCTFail("번역할 원문이 인계되어야 합니다.")
        }
        XCTAssertEqual(text, "bonjour")
    }

    func testOpenCompletedSessionPresentsAndQueuesExistingResult() {
        let coordinator = MainWindowCoordinator()
        let host = MainWindowHost(
            coordinator: coordinator,
            makeWindow: {
                NSWindow(
                    contentRect: NSRect(x: 0, y: 0, width: 200, height: 200),
                    styleMask: [.titled, .closable],
                    backing: .buffered,
                    defer: false
                )
            },
            presentAsRegularApp: {}
        )
        let session = TranslationSession(
            messages: [
                Message(role: .user, content: "hello"),
                Message(role: .assistant, content: "안녕하세요")
            ],
            sourceLanguage: "en",
            targetLanguage: "ko"
        )

        host.openCompletedSession(session)

        guard case let .completed(queuedSession) = coordinator.consumePendingTranslationEntry() else {
            return XCTFail("완료된 Translation Session이 인계되어야 합니다.")
        }
        XCTAssertEqual(queuedSession.id, session.id)
    }

    func testToggleSidebarDelegatesToCoordinator() {
        let coordinator = MainWindowCoordinator()
        let host = MainWindowHost(
            coordinator: coordinator,
            makeWindow: {
                NSWindow(
                    contentRect: NSRect(x: 0, y: 0, width: 200, height: 200),
                    styleMask: [.titled, .closable],
                    backing: .buffered,
                    defer: false
                )
            },
            presentAsRegularApp: {}
        )

        host.toggleSidebar()

        XCTAssertEqual(coordinator.sidebarPresentation, .iconOnly)
    }

    func testClearWindowDismissesSettingsPresentation() {
        let coordinator = MainWindowCoordinator()
        let host = MainWindowHost(
            coordinator: coordinator,
            makeWindow: {
                NSWindow(
                    contentRect: NSRect(x: 0, y: 0, width: 200, height: 200),
                    styleMask: [.titled, .closable],
                    backing: .buffered,
                    defer: false
                )
            },
            presentAsRegularApp: {}
        )

        host.showSettings()
        guard let window = host.window else {
            return XCTFail("메인 창이 생성되어야 합니다.")
        }
        XCTAssertTrue(coordinator.isSettingsPresented)

        host.clearWindowIfMatching(window)

        XCTAssertNil(host.window)
        XCTAssertFalse(coordinator.isSettingsPresented)
    }
}
