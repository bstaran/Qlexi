@testable import ELQ
import XCTest

@MainActor
final class MainWindowCoordinatorTests: XCTestCase {
    func testShowSettingsSelectsSettingsTab() {
        let coordinator = MainWindowCoordinator()
        coordinator.selectTab(.history)

        coordinator.showSettings()

        XCTAssertEqual(coordinator.selectedTab, .settings)
    }

    func testOpenTranslateSelectsTranslateAndQueuesText() {
        let coordinator = MainWindowCoordinator()
        coordinator.showSettings()

        coordinator.openTranslate(text: "  hello  ")

        XCTAssertEqual(coordinator.selectedTab, .translate)
        XCTAssertEqual(coordinator.consumePendingTranslateText(), "hello")
        XCTAssertNil(coordinator.consumePendingTranslateText())
    }

    func testOpenTranslateIgnoresBlankTextButStillSelectsTranslate() {
        let coordinator = MainWindowCoordinator()
        coordinator.showSettings()

        coordinator.openTranslate(text: "   ")

        XCTAssertEqual(coordinator.selectedTab, .translate)
        XCTAssertNil(coordinator.consumePendingTranslateText())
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

    func testDefaultSettingsCategoryIsGeneral() {
        let coordinator = MainWindowCoordinator()
        XCTAssertEqual(coordinator.selectedSettingsCategory, .general)
    }

    func testExitSettingsReturnsToTranslateAndKeepsCategory() {
        let coordinator = MainWindowCoordinator()
        coordinator.showSettings()
        coordinator.selectedSettingsCategory = .api
        coordinator.exitSettings()
        XCTAssertEqual(coordinator.selectedTab, .translate)
        XCTAssertEqual(coordinator.selectedSettingsCategory, .api)
    }
}
