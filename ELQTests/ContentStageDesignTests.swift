@testable import ELQ
import XCTest

final class ContentStageDesignTests: XCTestCase {
    func testContentStageUsesFlatStageFillWithoutCardChrome() throws {
        let source = try String(
            contentsOf: projectRootURL.appending(path: "ELQ/macOS/Views/Components/ContentStage.swift"),
            encoding: .utf8
        )

        XCTAssertTrue(source.contains("theme.stageBackground"))
        XCTAssertFalse(source.contains("GlassRadius"))
        XCTAssertFalse(source.contains("clipShape"))
        XCTAssertFalse(source.contains("subtleBorder"))
        XCTAssertFalse(source.contains("AppSpacing.medium"))
        XCTAssertFalse(source.contains(".padding("))
    }

    func testMainContentAreaWrapsWorkspacesInContentStage() throws {
        let content = try String(
            contentsOf: projectRootURL.appending(path: "ELQ/macOS/Views/MainPopoverView+Content.swift"),
            encoding: .utf8
        )

        XCTAssertTrue(content.contains("ContentStage"))
        XCTAssertFalse(
            content.contains(".background(theme.windowBackground)"),
            "Workspace fills should come from ContentStage, not per-panel windowBackground"
        )
    }

    func testCollectionPanelsStillForbidGlassRadiusReference() throws {
        for path in [
            "ELQ/macOS/Views/HistoryPanelView.swift",
            "ELQ/macOS/Views/VocabularyPanelView.swift"
        ] {
            let source = try String(
                contentsOf: projectRootURL.appending(path: path),
                encoding: .utf8
            )
            XCTAssertFalse(source.contains("GlassRadius"), path)
        }
    }

    private var projectRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }
}
