@testable import QLexi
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
            .appending(path: "QLexi/macOS/Views/Components/Theme/ThemeColors.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(source.contains("brandPrimary"))
        XCTAssertTrue(source.contains("brandPrimaryMuted"))
        XCTAssertTrue(source.contains("brandTintSurface"))
        XCTAssertTrue(source.contains("stageBackground"))
        XCTAssertFalse(source.contains("var glowBlue"))
        XCTAssertFalse(source.contains("var glowPurple"))
    }

    func testAnyThemeColorsExposesBrandPrimaryTokens() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appending(path: "QLexi/macOS/Views/Components/Theme/AnyThemeColors.swift")
        let source = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(source.contains("brandPrimary"))
        XCTAssertTrue(source.contains("brandPrimaryMuted"))
        XCTAssertTrue(source.contains("brandTintSurface"))
        XCTAssertTrue(source.contains("stageBackground"))
        XCTAssertFalse(source.contains("glowBlue"))
        XCTAssertFalse(source.contains("glowPurple"))
    }

    func testSystemThemeExposesBrandTintSurfaceAndDifferentiatedPanes() throws {
        let source = try String(
            contentsOf: projectRootURL.appending(path: "QLexi/macOS/Views/Components/Theme/ThemeColors.swift"),
            encoding: .utf8
        )
        XCTAssertTrue(source.contains("brandTintSurface"))
        XCTAssertTrue(source.contains("var brandTintSurface"))
        // Input stays textBackground; output uses controlBackground for contrast.
        XCTAssertTrue(source.contains("textBackgroundColor"))
        XCTAssertTrue(
            source.contains("let outputBackground = Color(nsColor: .controlBackgroundColor)"),
            "outputBackground should differ from inputBackground (controlBackgroundColor)"
        )
        XCTAssertFalse(
            source.contains("let outputBackground = Color(nsColor: .textBackgroundColor)"),
            "outputBackground must not equal inputBackground's textBackgroundColor"
        )
    }

    func testGlassRadiusScaleMatchesDesignSpec() {
        XCTAssertEqual(GlassRadius.small, 8)
        XCTAssertEqual(GlassRadius.medium, 12)
        XCTAssertEqual(GlassRadius.large, 16)
    }

    func testCollectionPanelsStillForbidGlassRadiusReference() throws {
        // CollectionWorkspaceDesignTests와 동일 계약 — 회귀 가드
        for path in [
            "QLexi/macOS/Views/HistoryPanelView.swift",
            "QLexi/macOS/Views/VocabularyPanelView.swift"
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
