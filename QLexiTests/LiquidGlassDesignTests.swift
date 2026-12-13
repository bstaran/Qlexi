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

    // MARK: - GlassProposal Core Components

    func testIconNavigationBarUsesFloatingCapsuleGlassAndImprovedContrast() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/IconNavigationBar.swift"
        )

        XCTAssertTrue(source.contains("LiquidGlassContainer"))
        XCTAssertTrue(source.contains(".liquidGlassSurface(in: Capsule())"))
        XCTAssertTrue(source.contains("GlassRadius.large"))
        XCTAssertTrue(source.contains("theme.brandPrimaryMuted"))
        XCTAssertTrue(source.contains("theme.brandPrimary"))
        XCTAssertTrue(source.contains("theme.subtleBorder"))
        XCTAssertTrue(source.contains("theme.textSecondary"))
        XCTAssertTrue(source.contains("theme.dividerColor"))
        XCTAssertFalse(source.contains("theme.textTertiary"))
        XCTAssertFalse(source.contains("VisualEffectView"))
        XCTAssertFalse(source.contains(".shadow("))
    }

    func testWorkspaceHeaderUsesGlassCapsuleToolbarAndHoverOverlaySearch() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/WorkspaceHeader.swift"
        )

        XCTAssertTrue(source.contains("WorkspaceHeaderToolbar"))
        XCTAssertTrue(source.contains("LiquidGlassContainer"))
        XCTAssertTrue(source.contains(".liquidGlassSurface(in: Capsule())"))
        XCTAssertEqual(WorkspaceHeaderToolbarMetrics.height, 32)
        XCTAssertEqual(WorkspaceHeaderToolbarMetrics.cornerRadius, GlassRadius.large)
        XCTAssertTrue(source.contains("theme.hoverOverlay"))
        XCTAssertTrue(source.contains("theme.brandPrimaryMuted"))
        XCTAssertTrue(source.contains("theme.brandPrimary"))
    }

    func testCollectionHeadersDisplayItemCountsAndToolbarControls() throws {
        let history = try sourceContents(at: "QLexi/macOS/Views/HistoryPanelView.swift")
        let vocabulary = try sourceContents(at: "QLexi/macOS/Views/VocabularyPanelView.swift")

        XCTAssertTrue(history.contains("displayedSessions.count"))
        XCTAssertTrue(history.contains("typography.metadata"))
        XCTAssertTrue(history.contains("WorkspaceHeaderSearchContainer"))
        XCTAssertTrue(history.contains("WorkspaceHeaderToolbarChipLabel"))
        XCTAssertTrue(history.contains(".tint(theme.brandPrimary)"))

        XCTAssertTrue(vocabulary.contains("vocabularyViewModel.filteredWords.count"))
        XCTAssertTrue(vocabulary.contains("typography.metadata"))
        XCTAssertTrue(vocabulary.contains("WorkspaceHeaderSearchContainer"))
        XCTAssertTrue(vocabulary.contains("WorkspaceHeaderToolbarChipLabel"))
        XCTAssertTrue(vocabulary.contains(".tint(theme.brandPrimary)"))
        XCTAssertTrue(vocabulary.contains("theme.statusInfo"))
        XCTAssertTrue(vocabulary.contains("theme.statusWarning"))
        XCTAssertTrue(vocabulary.contains("theme.statusSuccess"))
        XCTAssertFalse(vocabulary.contains("return .blue"))
        XCTAssertFalse(vocabulary.contains("return .orange"))
        XCTAssertFalse(vocabulary.contains("return .green"))
    }

    func testInsightCardUsesGlassSurfaceIconChipPrimaryTitleAndMarkdown() throws {
        let card = try sourceContents(at: "QLexi/macOS/Views/Components/InsightCard.swift")
        let pane = try sourceContents(at: "QLexi/macOS/Views/Components/InsightsPaneView.swift")
        let markdown = try sourceContents(
            at: "QLexi/macOS/Views/Components/HUDMarkdownDocumentView.swift"
        )

        XCTAssertTrue(card.contains(".liquidGlassSurface(in:"))
        XCTAssertTrue(card.contains("GlassRadius.large"))
        XCTAssertTrue(card.contains("GlassRadius.small"))
        XCTAssertTrue(card.contains("width: 28, height: 28"))
        XCTAssertTrue(card.contains("AppSpacing.medium"))
        XCTAssertTrue(card.contains(".foregroundStyle(theme.textPrimary)"))
        XCTAssertTrue(card.contains("HUDMarkdownDocumentView(markdown: content, bodyRole: .supporting)"))
        XCTAssertFalse(card.contains("Label(title, systemImage: icon)"))

        XCTAssertTrue(pane.contains("LiquidGlassContainer"))
        XCTAssertTrue(pane.contains(".background(theme.insightsBackground)"))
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

        XCTAssertTrue(source.contains("settingsFooterIconColor"))
        XCTAssertTrue(source.contains("theme.brandPrimary"))
        XCTAssertTrue(source.contains("theme.textPrimary"))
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
