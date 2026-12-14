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
        XCTAssertEqual(AppFeedbackTiming.successDuration, 2.0, accuracy: 0.0001)
        XCTAssertEqual(AppMotion.successFeedbackDuration, AppFeedbackTiming.successDuration, accuracy: 0.0001)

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

    func testViewsEnforcePhase1DesignTokenSourceGuards() throws {
        let viewsDirectory = projectRootURL.appending(path: "QLexi/macOS/Views")
        let enumerator = try XCTUnwrap(
            FileManager.default.enumerator(at: viewsDirectory, includingPropertiesForKeys: nil)
        )
        let swiftFiles = enumerator.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        XCTAssertFalse(swiftFiles.isEmpty)

        let cornerRadiusRegex = try NSRegularExpression(pattern: #"cornerRadius:\s*[0-9]"#)
        let spacingOffsetRegex = try NSRegularExpression(pattern: #"AppSpacing\.[A-Za-z]+\s*[+-]\s*[0-9]"#)

        for fileURL in swiftFiles {
            let relativePath = fileURL.path.replacingOccurrences(of: projectRootURL.path + "/", with: "")
            let source = try String(contentsOf: fileURL, encoding: .utf8)
            let range = NSRange(source.startIndex..<source.endIndex, in: source)

            XCTAssertEqual(
                cornerRadiusRegex.numberOfMatches(in: source, range: range),
                0,
                "Hardcoded cornerRadius found in \(relativePath)"
            )
            XCTAssertFalse(source.contains(".tracking("), "Unexpected .tracking( in \(relativePath)")
            XCTAssertFalse(source.contains("lineWidth: 1.5"), "Unexpected lineWidth: 1.5 in \(relativePath)")
            XCTAssertFalse(
                source.contains("struct HUDIconButton"),
                "HUDIconButton should be replaced by IconButton in \(relativePath)"
            )

            for line in source.components(separatedBy: .newlines) where !line.contains("compactMode ?") {
                let lineRange = NSRange(line.startIndex..<line.endIndex, in: line)
                XCTAssertEqual(
                    spacingOffsetRegex.numberOfMatches(in: line, range: lineRange),
                    0,
                    "Unexpected AppSpacing offset in \(relativePath): \(line)"
                )
            }
        }

        let insights = try String(
            contentsOf: projectRootURL.appending(path: "QLexi/macOS/Views/Components/InsightsPaneView.swift"),
            encoding: .utf8
        )
        XCTAssertFalse(insights.contains("statusInfo"))
        XCTAssertFalse(insights.contains("statusWarning"))

        let vocabulary = try String(
            contentsOf: projectRootURL.appending(path: "QLexi/macOS/Views/VocabularyPanelView.swift"),
            encoding: .utf8
        )
        XCTAssertFalse(vocabulary.contains("statusColor("))
    }

    private var projectRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }
}
