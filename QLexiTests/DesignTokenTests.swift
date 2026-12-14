@testable import QLexi
import SwiftUI
import XCTest

final class DesignTokenTests: XCTestCase {
    func testAppSpacingScaleMatchesDesignSpec() {
        XCTAssertEqual(AppSpacing.xxSmall, 2)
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
        XCTAssertEqual(AppRadius.xSmall, 4)
        XCTAssertEqual(AppRadius.small, 8)
        XCTAssertEqual(AppRadius.medium, 12)
        XCTAssertEqual(AppRadius.large, 16)
        XCTAssertEqual(GlassRadius.xSmall, AppRadius.xSmall)
        XCTAssertEqual(GlassRadius.small, AppRadius.small)
        XCTAssertEqual(GlassRadius.medium, AppRadius.medium)
        XCTAssertEqual(GlassRadius.large, AppRadius.large)
    }

    func testAppLayoutConstantsMatchDesignSpec() {
        XCTAssertEqual(AppLayout.controlSmall, 22)
        XCTAssertEqual(AppLayout.controlMedium, 28)
        XCTAssertEqual(AppLayout.controlLarge, 32)
        XCTAssertEqual(AppLayout.iconSmall, 12)
        XCTAssertEqual(AppLayout.iconMedium, 16)
        XCTAssertEqual(AppLayout.iconLarge, 20)
        XCTAssertEqual(AppLayout.iconXLarge, 32)
        XCTAssertEqual(AppLayout.sidebarExpanded, 200)
        XCTAssertEqual(AppLayout.sidebarIconOnly, 64)
        XCTAssertEqual(AppLayout.workspaceHeaderHeight, 44)
        XCTAssertEqual(AppLayout.navButtonSize, 48)
        XCTAssertEqual(AppLayout.searchFieldWidth, 220)
        XCTAssertEqual(AppLayout.formFieldWidth, 260)
        XCTAssertEqual(AppLayout.popoverWidth, 280)
        XCTAssertEqual(AppLayout.hudWidth, 320)
    }

    func testStrokeOpacityShadowAndSuccessFeedbackTokensMatchDesignSpec() {
        XCTAssertEqual(AppStroke.hairline, 1)
        XCTAssertEqual(AppStroke.focus, 2)
        XCTAssertEqual(AppOpacity.disabled, 0.4, accuracy: 0.0001)
        XCTAssertEqual(AppMotion.successFeedbackDuration, 2.0, accuracy: 0.0001)

        XCTAssertEqual(AppShadowToken.control.spec(for: .light), AppShadowSpec(opacity: 0.12, radius: 1, y: 1))
        XCTAssertEqual(AppShadowToken.control.spec(for: .dark), AppShadowSpec(opacity: 0.30, radius: 1, y: 1))
        XCTAssertEqual(AppShadowToken.floating.spec(for: .light), AppShadowSpec(opacity: 0.18, radius: 15, y: 10))
        XCTAssertEqual(AppShadowToken.floating.spec(for: .dark), AppShadowSpec(opacity: 0.40, radius: 15, y: 10))
        XCTAssertEqual(AppShadowToken.modal.spec(for: .light), AppShadowSpec(opacity: 0.22, radius: 28, y: 14))
        XCTAssertEqual(AppShadowToken.modal.spec(for: .dark), AppShadowSpec(opacity: 0.48, radius: 28, y: 14))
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
