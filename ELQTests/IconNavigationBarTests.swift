@testable import ELQ
import XCTest

final class IconNavigationBarTests: XCTestCase {
    // MARK: - Calm Selection

    func testSelectionIndicatorHasNoShadowOrGlow() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/IconNavigationBar.swift")

        XCTAssertFalse(source.contains(".shadow("))
        XCTAssertFalse(source.contains("shadow(color:"))
        XCTAssertFalse(source.contains("glow"))
    }

    func testSelectedStateUsesCalmHoverOverlayOrDotWithoutShadow() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/IconNavigationBar.swift")

        let usesHoverOverlay = source.contains("theme.hoverOverlay")
        let usesDot = source.contains("frame(width: 6, height: 6)")
            || source.contains(".frame(width: 6)")
        XCTAssertTrue(
            usesHoverOverlay || usesDot,
            "Selected state should use theme.hoverOverlay or a 6pt indicator without shadow"
        )
        XCTAssertFalse(source.contains(".shadow("))
    }

    // MARK: - Icon-only Settings Rail

    func testIconOnlySettingsShowsBackAndCategoryIcons() throws {
        let host = try sourceContents(at: "ELQ/macOS/Views/MainPopoverView+Sidebar.swift")
        XCTAssertTrue(host.contains("case .iconOnly:"))
        XCTAssertTrue(host.contains("SettingsIconRailView"))

        let rail = try sourceContents(at: "ELQ/macOS/Views/Settings/SettingsIconRailView.swift")
        XCTAssertTrue(rail.contains("exitSettings()"))
        XCTAssertTrue(rail.contains("selectedSettingsCategory"))
        XCTAssertTrue(rail.contains("SettingsWorkspace.Category.allCases"))
        XCTAssertTrue(rail.contains("SidebarPresentation.iconOnly.width"))
        XCTAssertTrue(rail.contains("Back to Translate"))
        XCTAssertFalse(rail.contains("MainNavigation.primaryTabs"))
        XCTAssertFalse(rail.contains("MainNavigation.settingsTab"))

        let sidebar = try sourceContents(at: "ELQ/macOS/Views/Settings/SettingsSidebarView.swift")
        XCTAssertTrue(sidebar.contains("exitSettings()"))
        XCTAssertTrue(sidebar.contains("SettingsWorkspace.Category"))
    }

    // MARK: - Settings Entry

    func testSettingsEntrySelectsSettingsWorkspaceTab() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/IconNavigationBar.swift")

        XCTAssertFalse(source.contains("@Environment(\\.openSettings)"))
        XCTAssertFalse(source.contains("openSettings()"))
        XCTAssertTrue(source.contains("MainNavigation.settingsTab"))
        XCTAssertTrue(source.contains("selectedTab = tab"))
        XCTAssertEqual(MainNavigation.settingsTab.icon, "gearshape")
        XCTAssertEqual(MainNavigation.settingsTab.label, "Settings")
        XCTAssertTrue(
            source.contains(".accessibilityLabel(tab.label)")
                || source.contains("accessibilityLabel(tab.label)")
        )
    }

    // MARK: - Navigation Tabs

    func testAllPrimaryNavigationTabsAppear() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/IconNavigationBar.swift")

        XCTAssertTrue(source.contains("MainNavigation.primaryTabs"))
        XCTAssertEqual(MainNavigation.primaryTabs, [.translate, .history, .vocabulary])
    }

    func testTabAccessibilityLabelsUseTabLabel() throws {
        let source = try sourceContents(at: "ELQ/macOS/Views/Components/IconNavigationBar.swift")

        XCTAssertTrue(
            source.contains("accessibilityLabel(tab.label)")
                || source.contains(".accessibilityLabel(tab.label)")
        )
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
