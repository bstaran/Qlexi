@testable import ELQ
import XCTest

final class ContentStageDesignTests: XCTestCase {
    func testContentStageUsesInsetCanvasTokens() throws {
        let source = try String(
            contentsOf: projectRootURL.appending(path: "ELQ/macOS/Views/Components/ContentStage.swift"),
            encoding: .utf8
        )

        XCTAssertTrue(source.contains("GlassRadius.large"))
        XCTAssertTrue(source.contains("theme.stageBackground"))
        XCTAssertTrue(source.contains("AppSpacing.medium"))
        XCTAssertTrue(source.contains("theme.subtleBorder"))
        XCTAssertTrue(source.contains("clipShape"))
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
