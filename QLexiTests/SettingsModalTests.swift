@testable import QLexi
import XCTest

final class SettingsModalTests: XCTestCase {
    // MARK: - Modal Layout

    func testModalSizeClampsToMaximumOnDefaultAndLargeWindows() {
        let defaultWindow = CGSize(width: 1180, height: 760)
        let largeWindow = CGSize(width: 1600, height: 1000)

        XCTAssertEqual(
            SettingsModalLayout.modalSize(for: defaultWindow),
            CGSize(width: SettingsModalLayout.maxWidth, height: SettingsModalLayout.maxHeight)
        )
        XCTAssertEqual(
            SettingsModalLayout.modalSize(for: largeWindow),
            CGSize(width: SettingsModalLayout.maxWidth, height: SettingsModalLayout.maxHeight)
        )
    }

    func testModalSizePreservesMarginsOnMinimumWindowSize() {
        let minWindow = CGSize(
            width: MainPopoverView.Layout.windowMinWidth,
            height: MainPopoverView.Layout.windowMinHeight
        )
        let size = SettingsModalLayout.modalSize(for: minWindow)

        XCTAssertEqual(size.width, minWindow.width - SettingsModalLayout.horizontalMargin * 2)
        XCTAssertEqual(size.height, minWindow.height - SettingsModalLayout.verticalMargin * 2)
        XCTAssertEqual(SettingsModalLayout.sidebarWidth, AppLayout.sidebarExpanded)
        XCTAssertGreaterThan(size.width, SettingsModalLayout.sidebarWidth)
        XCTAssertGreaterThan(size.height, 400)
    }

    func testModalSizeNeverReturnsNegativeDimensions() {
        let tiny = CGSize(width: 20, height: 20)
        let size = SettingsModalLayout.modalSize(for: tiny)

        XCTAssertEqual(size, .zero)
    }

    // MARK: - Modal Behavior Contracts

    func testSettingsModalIsCenteredAndDismissibleByBackdropAndEscape() throws {
        let modal = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsModalView.swift")
        let main = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")

        XCTAssertTrue(modal.contains("ZStack(alignment: .center)"))
        XCTAssertTrue(modal.contains("alignment: .center"))
        XCTAssertTrue(modal.contains("backdropScrim"))
        XCTAssertTrue(modal.contains(".onTapGesture"))
        XCTAssertTrue(modal.contains("onClose()"))

        XCTAssertTrue(main.contains("if coordinator.isSettingsPresented"))
        XCTAssertTrue(main.contains(".allowsHitTesting(!coordinator.isSettingsPresented)"))
        XCTAssertTrue(main.contains(".onExitCommand"))
        XCTAssertTrue(main.contains("coordinator.exitSettings()"))
    }

    func testWindowMovementIsLockedWhileSettingsModalIsPresented() throws {
        let host = try sourceContents(at: "QLexi/macOS/Services/MainWindowHost.swift")
        let appDelegate = try sourceContents(at: "QLexi/AppDelegate.swift")

        XCTAssertTrue(host.contains("window.isMovable = !coordinator.isSettingsPresented"))
        XCTAssertTrue(host.contains("window.isMovableByWindowBackground = false"))
        XCTAssertTrue(appDelegate.contains("handleSettingsPresentationChange"))
        XCTAssertTrue(appDelegate.contains("window.isMovable = !mainWindowCoordinator.isSettingsPresented"))
    }

    func testSettingsModalScrimCoversTitlebarAndSeparatesPanesBySurfaceTone() throws {
        let modal = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsModalView.swift")
        let sidebar = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsSidebarView.swift")

        XCTAssertTrue(modal.contains(".ignoresSafeArea(.container, edges: .top)"))
        XCTAssertFalse(modal.contains("Divider()"))
        XCTAssertTrue(sidebar.contains(".background(theme.outerBackground)"))
        XCTAssertFalse(sidebar.contains("Divider()"))
    }

    // MARK: - Helpers

    private var projectRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func sourceContents(at path: String) throws -> String {
        let url = projectRootURL.appending(path: path)
        return try String(contentsOf: url, encoding: .utf8)
    }
}
