@testable import QLexi
import XCTest

final class WordMeaningPanelDesignTests: XCTestCase {
    func testWordMeaningPanelUsesSurfaceCardTagFlowBookmarkAndSavedBadge() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/WordMeaningPanelView.swift"
        )

        XCTAssertTrue(source.contains("SurfaceCard(.card)"))
        XCTAssertTrue(source.contains("typography.workspaceTitle"))
        XCTAssertTrue(source.contains("TagFlow("))
        XCTAssertTrue(source.contains("emphasis: .strong"))
        XCTAssertTrue(source.contains("systemImage: \"bookmark\""))
        XCTAssertTrue(source.contains("Badge("))
        XCTAssertTrue(source.contains("systemImage: \"bookmark.fill\""))
        XCTAssertTrue(source.contains("\"character.book.closed\""))
        XCTAssertFalse(source.contains("square.and.arrow.down"))
        XCTAssertFalse(source.contains(".stroke("))
        XCTAssertFalse(source.contains("theme.cardBackground"))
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
