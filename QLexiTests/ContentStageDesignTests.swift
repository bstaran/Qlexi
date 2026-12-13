@testable import QLexi
import XCTest

final class ContentStageDesignTests: XCTestCase {
    func testContentStageUsesTopLeadingRoundedStageFrame() throws {
        let source = try String(
            contentsOf: projectRootURL.appending(path: "QLexi/macOS/Views/Components/ContentStage.swift"),
            encoding: .utf8
        )

        XCTAssertTrue(source.contains("theme.stageBackground"))
        XCTAssertTrue(source.contains("UnevenRoundedRectangle"))
        XCTAssertTrue(source.contains("topLeadingRadius: GlassRadius.large"))
        XCTAssertTrue(source.contains(".liquidGlass("))
        XCTAssertTrue(source.contains("in: stageShape"))
        XCTAssertFalse(source.contains("AppSpacing.medium"))
    }

    func testWorkspacesWrapBodiesInContentStageBelowUnifiedHeader() throws {
        let content = try String(
            contentsOf: projectRootURL.appending(path: "QLexi/macOS/Views/MainPopoverView+Content.swift"),
            encoding: .utf8
        )

        XCTAssertFalse(
            content.contains(".background(theme.windowBackground)"),
            "Workspace fills should come from ContentStage, not per-panel windowBackground"
        )

        for path in [
            "QLexi/macOS/Views/Components/TranslationWorkspaceView.swift",
            "QLexi/macOS/Views/HistoryPanelView.swift",
            "QLexi/macOS/Views/VocabularyPanelView.swift"
        ] {
            let source = try String(
                contentsOf: projectRootURL.appending(path: path),
                encoding: .utf8
            )
            XCTAssertTrue(source.contains("ContentStage"), "\(path) should wrap its body in ContentStage")
        }
    }

    func testCollectionPanelsStillForbidGlassRadiusReference() throws {
        for path in [
            "QLexi/macOS/Views/HistoryPanelView.swift",
            "QLexi/macOS/Views/VocabularyPanelView.swift"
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
