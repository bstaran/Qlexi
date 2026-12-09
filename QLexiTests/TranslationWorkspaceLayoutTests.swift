@testable import QLexi
import XCTest

final class TranslationWorkspaceLayoutTests: XCTestCase {
    func testStableWorkspaceUsesExpectedMinimumWidths() {
        XCTAssertEqual(
            MainPopoverView.Layout.sidebarWidth,
            SidebarPresentation.expanded.width
        )
        XCTAssertEqual(MainPopoverView.Layout.workspaceHeaderHeight, 44)
        XCTAssertEqual(MainPopoverView.Layout.inputPaneMinWidth, 220)
        XCTAssertEqual(MainPopoverView.Layout.outputPaneMinWidth, 240)
        XCTAssertEqual(MainPopoverView.Layout.translationWorkspaceMinWidth, 480)
        XCTAssertEqual(MainPopoverView.Layout.splitDividerWidth, 1)
        XCTAssertEqual(MainPopoverView.Layout.nativeSplitDividerAllowance, 10)
        XCTAssertEqual(MainPopoverView.Layout.insightsPaneMinWidth, 240)
        XCTAssertEqual(MainPopoverView.Layout.insightsPaneIdealWidth, 280)
        XCTAssertEqual(MainPopoverView.Layout.insightsPaneMaxWidth, 360)
        XCTAssertEqual(MainPopoverView.Layout.windowMinWidth, 970)
    }

    func testWorkspaceColumnsFitMinimumWindowIncludingDividerAllowance() {
        XCTAssertGreaterThanOrEqual(
            MainPopoverView.Layout.windowMinWidth,
            MainPopoverView.Layout.sidebarWidth
                + MainPopoverView.Layout.translationWorkspaceMinWidth
                + MainPopoverView.Layout.splitDividerWidth
                + MainPopoverView.Layout.insightsPaneMinWidth
        )
        XCTAssertGreaterThanOrEqual(
            MainPopoverView.Layout.translationWorkspaceMinWidth,
            MainPopoverView.Layout.inputPaneMinWidth
                + MainPopoverView.Layout.nativeSplitDividerAllowance
                + MainPopoverView.Layout.outputPaneMinWidth
        )
    }

    func testInsightsWidthRangeIsOrdered() {
        XCTAssertLessThanOrEqual(
            MainPopoverView.Layout.insightsPaneMinWidth,
            MainPopoverView.Layout.insightsPaneIdealWidth
        )
        XCTAssertLessThanOrEqual(
            MainPopoverView.Layout.insightsPaneIdealWidth,
            MainPopoverView.Layout.insightsPaneMaxWidth
        )
    }
}
