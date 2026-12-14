@testable import QLexi
import XCTest

final class IconNavigationBarTests: XCTestCase {
    // MARK: - Calm Selection

    func testSelectionIndicatorHasNoShadowOrGlow() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/IconNavigationBar.swift")

        XCTAssertFalse(source.contains(".shadow("))
        XCTAssertFalse(source.contains("shadow(color:"))
        XCTAssertFalse(source.contains("glow"))
    }

    func testSelectedStateUsesBrandPrimaryMutedWithoutShadow() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/IconNavigationBar.swift")
        let selectableRow = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/SelectableRow.swift"
        )

        XCTAssertTrue(source.contains("SelectableRow("))
        XCTAssertTrue(
            selectableRow.contains("theme.brandPrimaryMuted"),
            "Selected state should use theme.brandPrimaryMuted"
        )
        XCTAssertTrue(
            selectableRow.contains("theme.hoverOverlay"),
            "Non-selected hover should still use theme.hoverOverlay"
        )
        XCTAssertFalse(source.contains(".shadow("))
        XCTAssertFalse(selectableRow.contains(".shadow("))

        let settingsSidebar = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsSidebarView.swift")
        XCTAssertTrue(settingsSidebar.contains("SelectableRow("))

        let sidebar = try sourceContents(at: "QLexi/macOS/Views/Components/MainSidebarView.swift")
        XCTAssertTrue(sidebar.contains("SelectableRow("))
        XCTAssertTrue(sidebar.contains(".tint(theme.brandPrimary)"))
        XCTAssertTrue(selectableRow.contains("AppRadius.small"))
    }

    // MARK: - Modal Settings Sidebar

    func testIconOnlySidebarKeepsMainRailAndOpensSettingsModal() throws {
        let host = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView+Sidebar.swift")
        XCTAssertTrue(host.contains("case .iconOnly:"))
        XCTAssertTrue(host.contains("IconNavigationBar("))
        XCTAssertTrue(host.contains("coordinator.showSettings()"))
        XCTAssertFalse(host.contains("SettingsIconRailView"))

        let sidebar = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsSidebarView.swift")
        XCTAssertTrue(sidebar.contains("selectedCategory"))
        XCTAssertTrue(sidebar.contains("SettingsWorkspace.Category.allCases"))
    }

    // MARK: - Settings Entry

    func testSettingsEntryOpensSettingsModal() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/IconNavigationBar.swift")
        let selectableRow = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/SelectableRow.swift"
        )

        XCTAssertFalse(source.contains("@Environment(\\.openSettings)"))
        XCTAssertFalse(source.contains("openSettings()"))
        XCTAssertTrue(source.contains("MainNavigation.settingsTab"))
        XCTAssertTrue(source.contains("onShowSettings"))
        XCTAssertEqual(MainNavigation.settingsTab.icon, "gearshape")
        XCTAssertEqual(MainNavigation.settingsTab.label(in: .english), "Settings")
        XCTAssertEqual(MainNavigation.settingsTab.label(in: .korean), "설정")
        XCTAssertTrue(source.contains("tab.label(in: language)"))
        XCTAssertTrue(selectableRow.contains(".accessibilityLabel(title)"))
    }

    // MARK: - Navigation Tabs

    func testAllPrimaryNavigationTabsAppear() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/IconNavigationBar.swift")

        XCTAssertTrue(source.contains("MainNavigation.primaryTabs"))
        XCTAssertEqual(MainNavigation.primaryTabs, [.translate, .history, .vocabulary])
    }

    func testTabAccessibilityLabelsUseTabLabel() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/IconNavigationBar.swift")
        let selectableRow = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/SelectableRow.swift"
        )

        XCTAssertTrue(source.contains("tab.label(in: language)"))
        XCTAssertTrue(selectableRow.contains(".accessibilityLabel(title)"))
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
