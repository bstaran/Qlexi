@testable import QLexi
import XCTest

@MainActor
final class MainNavigationSelectionTests: XCTestCase {
    func testCoordinatorIsSelectionSourceOfTruthForVocabularyNavigation() {
        let coordinator = MainWindowCoordinator()

        coordinator.selectTab(.vocabulary)

        XCTAssertEqual(coordinator.selectedTab, .vocabulary)
        XCTAssertEqual(MainNavigation.primaryTabs, [.translate, .history, .vocabulary])
        XCTAssertEqual(MainNavigation.settingsTab, .settings)
    }

    func testPrimaryAndSettingsItemsShareOneModel() {
        XCTAssertEqual(MainSidebarItem.primaryItems.map(\.tab), MainNavigation.primaryTabs)
        XCTAssertEqual(MainNavigation.settingsItem.tab, .settings)
        XCTAssertEqual(MainNavigation.settingsItem.systemImage, "gearshape")
    }

    func testWorkspaceLoadsHaveSingleOwnersAndVocabularyHydratesForTranslation() throws {
        let parent = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView.swift")
        let sidebar = try sourceContents(at: "QLexi/macOS/Views/Components/MainSidebarView.swift")
        let history = try sourceContents(at: "QLexi/macOS/Views/HistoryPanelView.swift")
        let vocabulary = try sourceContents(at: "QLexi/macOS/Views/VocabularyPanelView.swift")
        let onAppear = try sourceSlice(
            parent,
            from: ".onAppear {",
            to: ".onChange(of: coordinator.pendingTranslationRevision)"
        )
        let vocabularyBody = try sourceSlice(
            vocabulary,
            from: "var body: some View",
            to: "// MARK: - Header"
        )

        XCTAssertFalse(parent.contains("func selectSidebarItemAction"))
        XCTAssertFalse(onAppear.contains("historyViewModel.loadSessions()"))
        XCTAssertTrue(onAppear.contains("vocabularyViewModel.loadWords()"))
        XCTAssertFalse(sidebar.contains("onSelectItem"))
        XCTAssertFalse(sidebar.contains(".onChange(of: selectedTab)"))
        XCTAssertTrue(history.contains(".task {"))
        XCTAssertTrue(history.contains("historyViewModel.loadSessions()"))
        XCTAssertFalse(vocabularyBody.contains(".task {"))
    }

    func testMainSidebarPinsSettingsBelowPrimaryList() throws {
        let sidebar = try sourceContents(at: "QLexi/macOS/Views/Components/MainSidebarView.swift")

        XCTAssertTrue(sidebar.contains("List(selection: primarySelection)"))
        XCTAssertTrue(sidebar.contains("MainNavigation.primaryItems"))
        XCTAssertTrue(sidebar.contains("MainNavigation.settingsItem"))
        XCTAssertTrue(sidebar.contains("settingsFooter"))
        XCTAssertTrue(sidebar.contains("selectedTab = settings.tab"))
        XCTAssertFalse(sidebar.contains("Divider()"))
        XCTAssertFalse(sidebar.contains(".tag(settings.tab)"))
    }

    func testSettingsModalHostsSettingsSidebarAndKeepsMainSidebarStable() throws {
        let sidebarHost = try sourceContents(at: "QLexi/macOS/Views/MainPopoverView+Sidebar.swift")
        let settingsModal = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsModalView.swift")
        let settingsSidebar = try sourceContents(at: "QLexi/macOS/Views/Settings/SettingsSidebarView.swift")

        XCTAssertFalse(sidebarHost.contains("SettingsSidebarView"))
        XCTAssertTrue(sidebarHost.contains("onShowSettings"))
        XCTAssertTrue(settingsModal.contains("SettingsSidebarView"))
        XCTAssertTrue(settingsModal.contains("SettingsWorkspace"))
        XCTAssertTrue(settingsSidebar.contains("SettingsWorkspace.Category"))
        XCTAssertTrue(
            settingsSidebar.contains("en: \"Settings\"")
                && settingsSidebar.contains("ko: \"설정\""),
            "Settings modal sidebar should localize its header"
        )
        let selectableRow = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/SelectableRow.swift"
        )
        XCTAssertTrue(settingsSidebar.contains("SelectableRow("))
        XCTAssertTrue(selectableRow.contains("theme.brandPrimaryMuted"))
        XCTAssertFalse(settingsSidebar.contains(".tint(theme.brandPrimary)"))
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

    private func sourceSlice(_ source: String, from start: String, to end: String) throws -> Substring {
        let startIndex = try XCTUnwrap(source.range(of: start)?.lowerBound)
        let endIndex = try XCTUnwrap(source.range(of: end, range: startIndex..<source.endIndex)?.lowerBound)
        return source[startIndex..<endIndex]
    }
}
