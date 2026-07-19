@testable import ELQ
import XCTest

final class MainNavigationSelectionTests: XCTestCase {
    func testProgrammaticVocabularyNavigationUsesSidebarSelectionSourceOfTruth() throws {
        let parent = try sourceContents(at: "ELQ/macOS/Views/MainPopoverView.swift")
        let sidebarHost = try sourceContents(at: "ELQ/macOS/Views/MainPopoverView+Sidebar.swift")
        let sidebar = try sourceContents(at: "ELQ/macOS/Views/Components/MainSidebarView.swift")
        let output = try sourceContents(at: "ELQ/macOS/Views/Components/OutputPaneView.swift")
        let parentState = try sourceSlice(
            parent,
            from: "@State var coordinator",
            to: "@State var historyViewModel"
        )
        let sidebarDeclaration = try sourceSlice(
            sidebar,
            from: "internal struct MainSidebarView: View",
            to: "@Environment"
        )
        let sidebarList = try sourceSlice(
            sidebar,
            from: "List(selection:",
            to: ".listStyle(.sidebar)"
        )
        let openVocabulary = try sourceSlice(
            output,
            from: "private func openVocabulary",
            to: "private func handleWordSelection"
        )

        XCTAssertTrue(openVocabulary.contains("selectedTab = .vocabulary"))
        XCTAssertTrue(parentState.contains("@State var selectedTab: NavigationTab"))
        XCTAssertFalse(parentState.contains("selectedSidebarItemID"))
        XCTAssertFalse(parent.contains("sidebarItemID(for:"))
        XCTAssertTrue(sidebarHost.contains("selectedTab: $selectedTab"))
        XCTAssertFalse(sidebarHost.contains("selectedItemID"))
        XCTAssertTrue(sidebarDeclaration.contains("@Binding internal var selectedTab: NavigationTab"))
        XCTAssertTrue(sidebarList.contains("List(selection: $selectedTab)"))
        XCTAssertTrue(sidebarList.contains(".tag(item.tab)"))
        XCTAssertFalse(sidebarList.contains("Optional("))
    }

    func testWorkspaceLoadsHaveSingleOwnersAndVocabularyHydratesForTranslation() throws {
        let parent = try sourceContents(at: "ELQ/macOS/Views/MainPopoverView.swift")
        let sidebar = try sourceContents(at: "ELQ/macOS/Views/Components/MainSidebarView.swift")
        let history = try sourceContents(at: "ELQ/macOS/Views/HistoryPanelView.swift")
        let vocabulary = try sourceContents(at: "ELQ/macOS/Views/VocabularyPanelView.swift")
        let onAppear = try sourceSlice(parent, from: ".onAppear {", to: ".onChange(of: coordinator.pendingAction)")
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

    func testSettingsHoverRegionExcludesOuterButtonSpacing() throws {
        let sidebar = try sourceContents(at: "ELQ/macOS/Views/Components/MainSidebarView.swift")
        let settingsButton = try sourceSlice(
            sidebar,
            from: "Button {\n                selectedTab = .settings",
            to: "        .background(\n            VisualEffectView"
        )
        let hoverIndex = try XCTUnwrap(settingsButton.range(of: ".onHover")?.lowerBound)
        let horizontalPaddingIndex = try XCTUnwrap(
            settingsButton.range(of: ".padding(.horizontal, 6)")?.lowerBound
        )
        let verticalPaddingIndex = try XCTUnwrap(
            settingsButton.range(of: ".padding(.vertical, 6)")?.lowerBound
        )

        XCTAssertTrue(settingsButton.contains(".contentShape(Rectangle())"))
        XCTAssertTrue(settingsButton.contains("theme.hoverOverlay"))
        XCTAssertTrue(settingsButton.contains("isSettingsHovered"))
        XCTAssertLessThan(hoverIndex, horizontalPaddingIndex)
        XCTAssertLessThan(hoverIndex, verticalPaddingIndex)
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
