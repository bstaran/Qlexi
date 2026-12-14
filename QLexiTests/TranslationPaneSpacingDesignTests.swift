@testable import QLexi
import XCTest

final class TranslationPaneSpacingDesignTests: XCTestCase {
    func testReadingMaxWidthAndTypographyTokensMatchSpec() {
        XCTAssertEqual(AppLayout.readingMaxWidth, 560)
        XCTAssertEqual(ThemeTypography.default.bodyLineSpacing, 4)
        XCTAssertEqual(AppMotion.subtleOffset, AppSpacing.xSmall)
    }

    func testTranslationResultReplacesReadyEmptyStateWithSymmetricPlaceholder() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationResultSectionView.swift"
        )

        XCTAssertFalse(source.contains("EmptyState("))
        XCTAssertFalse(source.contains("minHeight: 160"))
        XCTAssertFalse(source.contains("번역 준비 완료"))
        XCTAssertFalse(source.contains("Ready to Translate"))
        XCTAssertTrue(source.contains("theme.textPlaceholder"))
        XCTAssertTrue(source.contains("번역 결과가 여기에 표시됩니다"))
        XCTAssertTrue(source.contains("Translation appears here"))
        XCTAssertTrue(source.contains(".lineSpacing(typography.bodyLineSpacing)"))
        XCTAssertGreaterThanOrEqual(
            source.components(separatedBy: ".lineSpacing(typography.bodyLineSpacing)").count - 1,
            3
        )
        XCTAssertGreaterThanOrEqual(
            source.components(separatedBy: ".transition(AppMotion.opacityTransition)").count - 1,
            5
        )
    }

    func testInputPaneUsesSectionHeaderProportionalPaddingAndAlignedEditor() throws {
        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/InputPaneView.swift"
        )

        XCTAssertTrue(source.contains("SectionHeader("))
        XCTAssertFalse(source.contains("typography.sectionTitle"))
        XCTAssertTrue(source.contains("compactMode ? AppSpacing.large : AppSpacing.xLarge"))
        XCTAssertTrue(source.contains("textEditorLineFragmentPadding"))
        XCTAssertTrue(source.contains(".padding(.horizontal, -Self.textEditorLineFragmentPadding)"))
        XCTAssertFalse(source.contains(".padding(.horizontal, AppSpacing.small)"))
        XCTAssertFalse(source.contains(".padding(.vertical, AppSpacing.small)"))
        XCTAssertTrue(source.contains(".lineSpacing(typography.bodyLineSpacing)"))
        XCTAssertTrue(source.contains(".frame(minHeight: AppLayout.controlMedium)"))
    }

    func testOutputPaneStatusBarAndOriginalSectionAlignSpacingAndReadingWidth() throws {
        let output = try sourceContents(
            at: "QLexi/macOS/Views/Components/OutputPaneView.swift"
        )
        let statusBar = try sourceContents(
            at: "QLexi/macOS/Views/Components/OutputStatusBarView.swift"
        )
        let original = try sourceContents(
            at: "QLexi/macOS/Views/Components/OriginalTextSectionView.swift"
        )

        XCTAssertTrue(output.contains("SectionHeader("))
        XCTAssertFalse(output.contains("typography.sectionTitle"))
        XCTAssertTrue(output.contains("compactMode ? AppSpacing.large : AppSpacing.xLarge"))
        XCTAssertTrue(output.contains("spacing: AppSpacing.xLarge"))
        XCTAssertTrue(output.contains("maxWidth: AppLayout.readingMaxWidth, alignment: .leading"))
        XCTAssertTrue(output.contains("TokenAlignedScrollView"))
        XCTAssertFalse(output.contains("tokenHorizontalPadding"))
        XCTAssertFalse(output.contains(".padding(.vertical, AppSpacing.xSmall)"))

        XCTAssertTrue(statusBar.contains(".frame(minHeight: AppLayout.controlMedium)"))
        XCTAssertTrue(statusBar.contains(".opacity(hasTranslation ? 1 : 0)"))
        XCTAssertTrue(statusBar.contains(".allowsHitTesting(hasTranslation)"))
        XCTAssertTrue(statusBar.contains(".accessibilityHidden(!hasTranslation)"))

        XCTAssertTrue(original.contains("Divider()"))
        XCTAssertTrue(original.contains("spacing: AppSpacing.medium"))
        XCTAssertTrue(original.contains("spacing: AppSpacing.small"))
        XCTAssertTrue(original.contains("alignsLeadingTextEdge: true"))
    }

    func testWordTokenizedViewAlignsLineHierarchyAndLeadingEdge() throws {
        XCTAssertEqual(
            WordTokenizedView.tokens(in: "  The   quick\tbrown  "),
            ["The", "quick", "brown"]
        )
        XCTAssertEqual(WordTokenizedView.tokens(in: "   "), [])

        let source = try sourceContents(
            at: "QLexi/macOS/Views/Components/WordTokenizedView.swift"
        )
        let directHUD = try sourceContents(
            at: "QLexi/macOS/Views/DirectTranslationView.swift"
        )

        XCTAssertFalse(source.contains(".padding(.vertical, AppSpacing.xxSmall)"))
        XCTAssertTrue(source.contains("FlowLayout(spacing: 0, lineSpacing: Self.tokenLineSpacing)"))
        XCTAssertTrue(source.contains("var alignsLeadingTextEdge = false"))
        XCTAssertTrue(source.contains("alignsLeadingTextEdge ? -Self.tokenHorizontalPadding : 0"))
        XCTAssertTrue(source.contains("struct TokenAlignedScrollView"))
        XCTAssertFalse(directHUD.contains("alignsLeadingTextEdge"))
    }

    func testHardcodedLayoutValuesAreTokenizedAndRestoreFeedbackHasNoBox() throws {
        let meaning = try sourceContents(
            at: "QLexi/macOS/Views/Components/WordMeaningPanelView.swift"
        )
        let footer = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationFooterView.swift"
        )
        let workspace = try sourceContents(
            at: "QLexi/macOS/Views/Components/TranslationWorkspaceView.swift"
        )

        XCTAssertFalse(meaning.contains("offset: 6"))
        XCTAssertTrue(meaning.contains("offset: AppMotion.subtleOffset"))

        XCTAssertFalse(footer.contains("height: 1"))
        XCTAssertTrue(footer.contains("height: AppStroke.hairline"))

        XCTAssertTrue(workspace.contains("@Environment(\\.compactMode)"))
        XCTAssertTrue(workspace.contains("compactMode ? AppSpacing.large : AppSpacing.xLarge"))
        XCTAssertFalse(workspace.contains("theme.hoverOverlay"))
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
