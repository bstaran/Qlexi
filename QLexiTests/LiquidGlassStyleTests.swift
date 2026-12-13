@testable import QLexi
import XCTest

final class LiquidGlassStyleTests: XCTestCase {
    // MARK: - Rendering Mode Resolution

    func testResolveSelectsNativeGlassWhenMacOS26Available() {
        XCTAssertEqual(
            LiquidGlassRenderingMode.resolve(isNativeGlassAvailable: true),
            .nativeGlass
        )
    }

    func testResolveSelectsMaterialFallbackBeforeMacOS26() {
        XCTAssertEqual(
            LiquidGlassRenderingMode.resolve(isNativeGlassAvailable: false),
            .materialFallback
        )
    }

    func testCurrentModeMatchesRuntimeAvailability() {
        let expected = LiquidGlassRenderingMode.resolve(
            isNativeGlassAvailable: ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 26
        )
        XCTAssertEqual(LiquidGlassRenderingMode.current, expected)
    }

    func testTopHighlightIsFallbackOnly() {
        XCTAssertTrue(LiquidGlassRenderingMode.materialFallback.showsTopHighlight)
        XCTAssertFalse(LiquidGlassRenderingMode.nativeGlass.showsTopHighlight)
    }

    // MARK: - Style Tokens

    func testTopHighlightOpacityMatchesLogoPaperSpec() {
        XCTAssertEqual(LiquidGlassStyle.topHighlightOpacity(isDark: false), 0.70, accuracy: 0.001)
        XCTAssertEqual(LiquidGlassStyle.topHighlightOpacity(isDark: true), 0.14, accuracy: 0.001)
        XCTAssertEqual(LiquidGlassStyle.topHighlightHeight, 1)
    }

    func testInsightCardFillOpacityMatchesDesignSpec() {
        XCTAssertEqual(LiquidGlassStyle.insightCardFillOpacity(isDark: false), 0.62, accuracy: 0.001)
        XCTAssertEqual(LiquidGlassStyle.insightCardFillOpacity(isDark: true), 0.55, accuracy: 0.001)
    }

    func testShadowTokensUseSpacingScaleAndShadowColor() throws {
        XCTAssertEqual(LiquidGlassStyle.shadowRadius, AppSpacing.xLarge)
        XCTAssertEqual(LiquidGlassStyle.shadowYOffset, AppSpacing.small)

        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/Theme/LiquidGlassModifier.swift"
        )
        XCTAssertTrue(source.contains("theme.shadowColor"))
        XCTAssertTrue(source.contains("theme.subtleBorder"))
        XCTAssertTrue(source.contains(".regularMaterial"))
        XCTAssertTrue(source.contains("glassEffect"))
        XCTAssertTrue(source.contains("#available(macOS 26"))
    }

    // MARK: - Centralized Branching

    func testGlassEffectAndMaterialFallbackStayInSharedModifier() throws {
        let modifierPath = "QLexi/macOS/Views/Components/Theme/LiquidGlassModifier.swift"
        let enumerator = FileManager.default.enumerator(
            at: projectRootURL.appending(path: "QLexi"),
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        )
        var scannedFileCount = 0
        while let fileURL = enumerator?.nextObject() as? URL {
            guard fileURL.pathExtension == "swift",
                  fileURL.path.hasSuffix(modifierPath) == false else {
                continue
            }
            scannedFileCount += 1
            let source = try String(contentsOf: fileURL, encoding: .utf8)
            XCTAssertFalse(source.contains("glassEffect"), fileURL.path)
            XCTAssertFalse(source.contains(".regularMaterial"), fileURL.path)
        }
        XCTAssertGreaterThan(scannedFileCount, 50)
    }

    // MARK: - Core Component Contracts

    func testCoreComponentsUseSharedLiquidGlassModifier() throws {
        let stage = try sourceContents(at: "QLexi/macOS/Views/Components/ContentStage.swift")
        XCTAssertTrue(stage.contains("topLeadingRadius: GlassRadius.large"))
        XCTAssertTrue(stage.contains(".liquidGlass("))
        XCTAssertTrue(stage.contains("in: stageShape"))

        let iconBar = try sourceContents(at: "QLexi/macOS/Views/Components/IconNavigationBar.swift")
        XCTAssertTrue(iconBar.contains("GlassRadius.large + AppSpacing.small"))
        XCTAssertTrue(iconBar.contains("theme.textSecondary"))
        XCTAssertTrue(iconBar.contains("theme.dividerColor"))
        XCTAssertTrue(iconBar.contains("liquidGlassPanel"))

        let insight = try sourceContents(at: "QLexi/macOS/Views/Components/InsightCard.swift")
        XCTAssertTrue(insight.contains(".liquidGlassPanel("))
        XCTAssertTrue(insight.contains("GlassRadius.small"))
        XCTAssertTrue(insight.contains("theme.textPrimary"))

        let header = try sourceContents(at: "QLexi/macOS/Views/Components/WorkspaceHeader.swift")
        XCTAssertTrue(header.contains(".liquidGlassToolbarCapsule()"))
    }

    func testLargeScrollPanesKeepSolidRoleTonesWithoutGlassNesting() throws {
        let expectations: [(path: String, token: String)] = [
            ("QLexi/macOS/Views/Components/OutputPaneView.swift", ".background(theme.outputBackground)"),
            ("QLexi/macOS/Views/Components/InsightsPaneView.swift", ".background(theme.insightsBackground)"),
            ("QLexi/macOS/Views/Components/TranslationFooterView.swift", ".background(theme.footerBackground)"),
            ("QLexi/macOS/Views/Settings/SettingsSidebarView.swift", ".background(theme.outerBackground)"),
            ("QLexi/macOS/Views/Settings/SettingsWorkspace.swift", ".background(theme.stageBackground)"),
            ("QLexi/macOS/Views/Settings/SettingsComponents.swift", ".background(theme.stageBackground)")
        ]
        for expectation in expectations {
            let source = try sourceContents(at: expectation.path)
            XCTAssertTrue(source.contains(expectation.token), expectation.path)
            XCTAssertFalse(source.contains(".liquidGlassPane("), expectation.path)
        }
    }

    func testIconTooltipUsesFixedSizeLabel() throws {
        let source = try sourceContents(at: "QLexi/macOS/Views/Components/IconNavigationBar.swift")
        XCTAssertTrue(source.contains(".lineLimit(1)"))
        XCTAssertTrue(source.contains(".fixedSize()"))
        XCTAssertTrue(source.contains(".padding(.top, MainPopoverView.Layout.workspaceHeaderHeight)"))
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
