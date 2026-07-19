@testable import ELQ
import XCTest

final class DesignTokenTests: XCTestCase {
    func testAppSpacingScaleMatchesDesignSpec() {
        XCTAssertEqual(AppSpacing.xSmall, 4)
        XCTAssertEqual(AppSpacing.small, 8)
        XCTAssertEqual(AppSpacing.medium, 12)
        XCTAssertEqual(AppSpacing.large, 16)
        XCTAssertEqual(AppSpacing.xLarge, 24)
    }

    func testSystemThemeExposesBrandPrimaryTokens() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "ELQ/macOS/Views/Components/Theme/ThemeColors.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(source.contains("brandPrimary"))
        XCTAssertTrue(source.contains("brandPrimaryMuted"))
        XCTAssertFalse(source.contains("var glowBlue"))
        XCTAssertFalse(source.contains("var glowPurple"))
    }

    func testAnyThemeColorsExposesBrandPrimaryTokens() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "ELQ/macOS/Views/Components/Theme/AnyThemeColors.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(source.contains("brandPrimary"))
        XCTAssertTrue(source.contains("brandPrimaryMuted"))
        XCTAssertFalse(source.contains("glowBlue"))
        XCTAssertFalse(source.contains("glowPurple"))
    }

    func testGlassRadiusScaleMatchesDesignSpec() {
        XCTAssertEqual(GlassRadius.small, 8)
        XCTAssertEqual(GlassRadius.medium, 12)
        XCTAssertEqual(GlassRadius.large, 16)
    }

    func testCollectionPanelsStillForbidGlassRadiusReference() throws {
        // CollectionWorkspaceDesignTests와 동일 계약 — 회귀 가드
        for path in [
            "ELQ/macOS/Views/HistoryPanelView.swift",
            "ELQ/macOS/Views/VocabularyPanelView.swift"
        ] {
            let source = try String(contentsOf: projectRootURL.appending(path: path), encoding: .utf8)
            XCTAssertFalse(source.contains("GlassRadius"), path)
        }
    }

    private var projectRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }
}
