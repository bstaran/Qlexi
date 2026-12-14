@testable import QLexi
import SwiftUI
import XCTest

final class LiquidGlassDesignTests: XCTestCase {
    // MARK: - Native SwiftUI Liquid Glass Utility

    func testLiquidGlassSurfaceUsesOnlyNativeGlassAndRegularMaterialFallback() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/Theme/LiquidGlassSurface.swift"
        )

        XCTAssertTrue(source.contains("#available(macOS 26.0, *)"))
        XCTAssertTrue(source.contains("GlassEffectContainer"))
        XCTAssertTrue(source.contains(".glassEffect("))
        XCTAssertTrue(source.contains(".background(.regularMaterial, in: shape)"))
        XCTAssertFalse(source.contains("VisualEffectView"))
        XCTAssertFalse(source.contains("glassPanelBackground"))
        XCTAssertFalse(source.contains("blur(radius:"))
        XCTAssertFalse(source.contains("Color.white.opacity("))
        XCTAssertFalse(source.contains("Color.black.opacity("))
    }

    func testFloatingSurfaceUsesPopoverMaterialHudBackgroundHairlineAndFloatingShadow() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/Theme/FloatingSurface.swift"
        )

        XCTAssertTrue(source.contains("VisualEffectView("))
        XCTAssertTrue(source.contains("material: .popover"))
        XCTAssertTrue(source.contains("theme.hudBackground"))
        XCTAssertTrue(source.contains("AppRadius.medium"))
        XCTAssertTrue(source.contains("AppStroke.hairline"))
        XCTAssertTrue(source.contains("theme.borderColor"))
        XCTAssertTrue(source.contains(".appShadow(.floating)"))
        XCTAssertFalse(source.contains(".glassEffect("))

        XCTAssertEqual(FloatingSurfaceMetrics.cornerRadius, AppRadius.medium)
        XCTAssertEqual(FloatingSurfaceMetrics.borderWidth, AppStroke.hairline)

        let contentRect = CGRect(x: 136, y: 464, width: 320, height: 160)
        let panelRect = FloatingSurfaceMetrics.panelFrame(forContentFrame: contentRect)
        XCTAssertEqual(
            FloatingSurfaceMetrics.contentFrame(forPanelFrame: panelRect),
            contentRect
        )
        XCTAssertGreaterThan(panelRect.width, contentRect.width)
        XCTAssertGreaterThan(panelRect.height, contentRect.height)
    }

    // MARK: - Main Window Chrome & Insight Surface Discipline

    func testMainWindowChromeAndInsightViewsForbidLiquidGlass() throws {
        let nonGlassPaths = [
            "QLexi/macOS/Views/Components/InsightCard.swift",
            "QLexi/macOS/Views/Components/InsightsPaneView.swift",
            "QLexi/macOS/Views/Components/IconNavigationBar.swift",
            "QLexi/macOS/Views/Components/WorkspaceHeader.swift",
            "QLexi/macOS/Views/Components/TranslationHeaderView.swift"
        ]

        for path in nonGlassPaths {
            let source = try sourceContents(at: path)
            XCTAssertFalse(source.contains(".liquidGlassSurface("), path)
            XCTAssertFalse(source.contains(".glassEffect("), path)
            XCTAssertFalse(source.contains("LiquidGlassContainer"), path)
            XCTAssertFalse(source.contains(".regularMaterial"), path)
            XCTAssertFalse(source.contains("glassPanelBackground"), path)
            XCTAssertFalse(source.contains("VisualEffectView"), path)
        }
    }

    func testIconNavigationBarImprovesDefaultContrastWithoutGlassCapsule() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/IconNavigationBar.swift"
        )
        let selectableRow = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/SelectableRow.swift"
        )

        XCTAssertTrue(source.contains("SelectableRow("))
        XCTAssertTrue(source.contains("size: .square"))
        XCTAssertTrue(selectableRow.contains("AppRadius.medium"))
        XCTAssertTrue(selectableRow.contains("theme.brandPrimaryMuted"))
        XCTAssertTrue(selectableRow.contains("theme.brandPrimary"))
        XCTAssertTrue(selectableRow.contains("theme.textSecondary"))
        XCTAssertTrue(selectableRow.contains("accessibilityReduceMotion"))
        XCTAssertFalse(source.contains("theme.textTertiary"))
        XCTAssertFalse(selectableRow.contains("theme.textTertiary"))
        XCTAssertFalse(source.contains("Capsule()"))
        XCTAssertFalse(source.contains("LiquidGlassContainer"))
        XCTAssertFalse(source.contains(".liquidGlassSurface("))
        XCTAssertFalse(source.contains(".glassEffect("))
        XCTAssertFalse(source.contains("VisualEffectView"))
        XCTAssertFalse(source.contains(".shadow("))
    }

    func testWorkspaceHeaderUsesNativeControlsWithoutGlassToolbarWrapper() throws {
        let header = try sourceContents(
            at: "QLexi/macOS/Views/Components/WorkspaceHeader.swift"
        )
        let translationHeader = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationHeaderView.swift"
        )

        XCTAssertFalse(header.contains("WorkspaceHeaderToolbar"))
        XCTAssertFalse(header.contains("WorkspaceHeaderSearchContainer"))
        XCTAssertFalse(header.contains("WorkspaceHeaderToolbarChipLabel"))
        XCTAssertFalse(header.contains("LiquidGlassContainer"))
        XCTAssertFalse(header.contains(".liquidGlassSurface("))
        XCTAssertFalse(header.contains(".glassEffect("))

        XCTAssertFalse(translationHeader.contains("WorkspaceHeaderToolbar"))
        XCTAssertFalse(translationHeader.contains("LiquidGlassContainer"))
        XCTAssertFalse(translationHeader.contains(".liquidGlassSurface("))
        XCTAssertFalse(translationHeader.contains(".glassEffect("))
        XCTAssertTrue(translationHeader.contains("accessibilityReduceMotion"))
    }

    func testCollectionHeadersUseNativeSearchAndPickersWithTokenizedStatusColors() throws {
        let history = try sourceContents(at: "QLexi/macOS/Views/HistoryPanelView.swift")
        let vocabulary = try sourceContents(at: "QLexi/macOS/Views/VocabularyPanelView.swift")

        XCTAssertTrue(history.contains(".textFieldStyle(.roundedBorder)"))
        XCTAssertTrue(history.contains(".pickerStyle(.menu)"))
        XCTAssertTrue(history.contains(".tint(theme.brandPrimary)"))
        XCTAssertFalse(history.contains("WorkspaceHeaderSearchContainer"))
        XCTAssertFalse(history.contains("WorkspaceHeaderToolbarChipLabel"))
        XCTAssertFalse(history.contains("displayedSessions.count"))
        XCTAssertFalse(history.contains(".liquidGlassSurface("))
        XCTAssertFalse(history.contains(".glassEffect("))
        XCTAssertFalse(history.contains("LiquidGlassContainer"))

        XCTAssertTrue(vocabulary.contains(".textFieldStyle(.roundedBorder)"))
        XCTAssertTrue(vocabulary.contains(".pickerStyle(.menu)"))
        XCTAssertTrue(vocabulary.contains(".tint(theme.brandPrimary)"))
        XCTAssertTrue(vocabulary.contains(".tint(theme.textSecondary)"))
        XCTAssertFalse(vocabulary.contains("theme.statusInfo"))
        XCTAssertFalse(vocabulary.contains("theme.statusWarning"))
        XCTAssertFalse(vocabulary.contains("theme.statusSuccess"))
        XCTAssertFalse(vocabulary.contains("statusColor("))
        XCTAssertFalse(vocabulary.contains("return .blue"))
        XCTAssertFalse(vocabulary.contains("return .orange"))
        XCTAssertFalse(vocabulary.contains("return .green"))
        XCTAssertFalse(vocabulary.contains("WorkspaceHeaderSearchContainer"))
        XCTAssertFalse(vocabulary.contains("WorkspaceHeaderToolbarChipLabel"))
        XCTAssertFalse(vocabulary.contains("filteredWords.count"))
        XCTAssertFalse(vocabulary.contains(".liquidGlassSurface("))
        XCTAssertFalse(vocabulary.contains(".glassEffect("))
        XCTAssertFalse(vocabulary.contains("LiquidGlassContainer"))
    }

    func testInsightCardRendersMarkdownWithoutGlassSurfaceAndKeepsFlatInsightsPane() throws {
        let card = try sourceContents(at: "QLexi/macOS/Views/Components/InsightCard.swift")
        let pane = try sourceContents(at: "QLexi/macOS/Views/Components/InsightsPaneView.swift")
        let markdown = try sourceContents(
            at: "QLexi/macOS/Views/Components/HUDMarkdownDocumentView.swift"
        )

        XCTAssertTrue(card.contains("Label(title, systemImage: icon)"))
        XCTAssertTrue(card.contains("HUDMarkdownDocumentView(markdown: content, bodyRole: .supporting)"))
        XCTAssertFalse(card.contains(".liquidGlassSurface("))
        XCTAssertFalse(card.contains(".glassEffect("))
        XCTAssertFalse(card.contains("LiquidGlassContainer"))
        XCTAssertFalse(card.contains("GlassRadius.large"))
        XCTAssertFalse(card.contains("chipBackground"))

        XCTAssertTrue(pane.contains(".background(theme.insightsBackground)"))
        XCTAssertFalse(pane.contains("theme.statusInfo"))
        XCTAssertFalse(pane.contains("theme.statusWarning"))
        XCTAssertFalse(card.contains("statusInfo"))
        XCTAssertFalse(pane.contains("LiquidGlassContainer"))
        XCTAssertFalse(pane.contains(".liquidGlassSurface("))
        XCTAssertFalse(pane.contains(".glassEffect("))

        XCTAssertTrue(markdown.contains("bodyRole: AppTypographyRole = .body"))
    }

    // MARK: - Surface Discipline Guards

    func testBaseTranslationPanesStayFlatWithoutGlassOrNestedBoxes() throws {
        let panePaths = [
            "QLexi/macOS/Views/Components/InputPaneView.swift",
            "QLexi/macOS/Views/Components/OutputPaneView.swift",
            "QLexi/macOS/Views/Components/InsightsPaneView.swift",
            "QLexi/macOS/Views/Components/TranslationFooterView.swift",
            "QLexi/macOS/Views/Components/ContentStage.swift"
        ]

        for path in panePaths {
            let source = try sourceContents(at: path)
            XCTAssertFalse(source.contains(".liquidGlassSurface("), path)
            XCTAssertFalse(source.contains(".glassEffect("), path)
            XCTAssertFalse(source.contains("LiquidGlassContainer"), path)
            XCTAssertFalse(source.contains(".regularMaterial"), path)
            XCTAssertFalse(source.contains("glassPanelBackground"), path)
        }
    }

    func testFloatingWindowsUseNativeLiquidGlassWithoutMaterialStacking() throws {
        let floatingPaths = [
            "QLexi/macOS/Views/DirectTranslationView.swift",
            "QLexi/macOS/Views/OCRLanguagePickerView.swift",
            "QLexi/macOS/Views/Components/WordMeaningFloatingWindow.swift"
        ]

        for path in floatingPaths {
            let source = try sourceContents(at: path)
            XCTAssertTrue(source.contains(".liquidGlassSurface("), path)
            XCTAssertTrue(source.contains("GlassRadius.medium"), path)
            XCTAssertFalse(source.contains("VisualEffectView"), path)
            XCTAssertFalse(source.contains("material: .popover"), path)
            XCTAssertFalse(source.contains("glassPanelBackground.opacity("), path)
        }

        let meaningWindow = try sourceContents(
            at: "QLexi/macOS/Views/Components/WordMeaningFloatingWindow.swift"
        )
        XCTAssertTrue(meaningWindow.contains("showsCardChrome: false"))
    }

    func testMainSidebarFooterHighlightsIconWithBrandPrimaryWhenSelected() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/MainSidebarView.swift"
        )
        let selectableRow = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/SelectableRow.swift"
        )

        XCTAssertTrue(source.contains("SelectableRow("))
        XCTAssertTrue(selectableRow.contains("theme.brandPrimary"))
        XCTAssertTrue(selectableRow.contains("theme.textPrimary"))
        XCTAssertTrue(selectableRow.contains("accessibilityReduceMotion"))
    }

    func testSettingsSegmentedPickersTintWithBrandPrimary() throws {
        let settingsPaths = [
            "QLexi/macOS/Views/Settings/GeneralSettingsView.swift",
            "QLexi/macOS/Views/Settings/AppearanceSettingsView.swift",
            "QLexi/macOS/Views/Settings/APISettingsView.swift"
        ]

        for path in settingsPaths {
            let source = try sourceContents(at: path)
            let normalized = source.filter { !$0.isWhitespace }
            XCTAssertTrue(
                normalized.contains(".pickerStyle(.segmented).tint(theme.brandPrimary)"),
                "\(path) segmented picker should tint with theme.brandPrimary"
            )
        }
    }

    func testReduceMotionAndCancelButtonConsistency() throws {
        let hotkey = try sourceContents(
            at: "QLexi/macOS/Views/Components/HotkeyRecorderView.swift"
        )
        XCTAssertTrue(hotkey.contains("accessibilityReduceMotion"))
        XCTAssertTrue(hotkey.contains("reduceMotion ? nil : AppMotion.feedbackAnimation"))

        let buttonStyle = try sourceContents(
            at: "QLexi/macOS/Views/Components/Primitives/AppButtonStyle.swift"
        )
        XCTAssertTrue(buttonStyle.contains(".buttonStyle(.bordered)"))
        for sheetPath in [
            "QLexi/macOS/Views/Settings/AddProviderProfileSheet.swift",
            "QLexi/macOS/Views/Settings/AddCustomProviderSheet.swift"
        ] {
            let source = try sourceContents(at: sheetPath)
            XCTAssertTrue(source.contains(".appButtonStyle(.secondary)"), sheetPath)
        }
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
