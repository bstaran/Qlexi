import XCTest
@testable import QLexi

@MainActor
final class SidebarPresentationTests: XCTestCase {
    func testToggleCyclesExpandedAndIconOnly() {
        let coordinator = MainWindowCoordinator()
        XCTAssertEqual(coordinator.sidebarPresentation, .expanded)

        coordinator.toggleSidebar()
        XCTAssertEqual(coordinator.sidebarPresentation, .iconOnly)

        coordinator.toggleSidebar()
        XCTAssertEqual(coordinator.sidebarPresentation, .expanded)
    }

    func testSidebarNeverFullyHidden() {
        let coordinator = MainWindowCoordinator()
        coordinator.toggleSidebar()
        XCTAssertNotEqual(
            String(describing: coordinator.sidebarPresentation),
            "hidden"
        )
        XCTAssertTrue(
            coordinator.sidebarPresentation == .expanded
                || coordinator.sidebarPresentation == .iconOnly
        )
    }
}
