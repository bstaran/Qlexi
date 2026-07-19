@testable import ELQ
import XCTest

@MainActor
final class MainWindowHostTests: XCTestCase {
    func testShowSettingsPresentsAndSelectsSettingsTab() {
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
        XCTAssertEqual(coordinator.selectedTab, .settings)
    }

    func testOpenTranslatePresentsAndQueuesText() {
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

        host.openTranslate(text: "bonjour")

        XCTAssertEqual(coordinator.selectedTab, .translate)
        XCTAssertEqual(coordinator.consumePendingTranslateText(), "bonjour")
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
}
